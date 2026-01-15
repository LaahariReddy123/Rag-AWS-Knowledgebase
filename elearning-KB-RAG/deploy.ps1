# Deployment script for E-Learning Application
# This script automates the deployment process described in DEPLOYMENT.md

param(
    [string]$StackName = "elearning-app",
    [string]$Region = "us-east-1",
    [string]$ProjectName = "elearning-app",
[string]$BedrockModelId = "anthropic.claude-3-haiku-20240307-v1:0",
    [string]$LambdaDeploymentBucket = "",
    [string]$AwsProfile = "sai-root",
    [switch]$SkipBuild = $false,
    [switch]$SkipStackDeploy = $false,
    [switch]$UpdateOnly = $false
)

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "E-Learning Application Deployment" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

function Test-Prerequisite {
    param([string]$Command, [string]$Name, [string]$InstallUrl = "")
    
    try {
        $null = Get-Command $Command -ErrorAction Stop
        Write-Host "✓ $Name found" -ForegroundColor Green
        return $true
    } catch {
        Write-Host "✗ $Name not found" -ForegroundColor Red
        if ($InstallUrl) {
            Write-Host "  Install from: $InstallUrl" -ForegroundColor Yellow
        }
        return $false
    }
}

Write-Host "Step 1: Checking prerequisites..." -ForegroundColor Yellow
$prereqsOk = $true
$prereqsOk = (Test-Prerequisite "aws" "AWS CLI" "https://aws.amazon.com/cli/") -and $prereqsOk
$prereqsOk = (Test-Prerequisite "java" "Java 17 JDK" "https://adoptium.net/") -and $prereqsOk
$prereqsOk = (Test-Prerequisite "mvn" "Maven" "https://maven.apache.org/download.cgi") -and $prereqsOk

if (-not $prereqsOk) {
    Write-Host "ERROR: Missing prerequisites. Please install them and try again." -ForegroundColor Red
    exit 1
}

if (-not [string]::IsNullOrWhiteSpace($AwsProfile)) {
    Write-Host ""
    Write-Host "Setting AWS CLI profile to '$AwsProfile'..." -ForegroundColor Yellow
    $env:AWS_PROFILE = $AwsProfile
} else {
    Write-Host ""
    Write-Host "AWS profile not specified; using default credentials" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Step 2: Verifying AWS credentials..." -ForegroundColor Yellow
try {
    $awsIdentity = aws sts get-caller-identity 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "AWS CLI not configured"
    }
    $accountId = ($awsIdentity | ConvertFrom-Json).Account
    Write-Host "✓ AWS credentials configured (Account: $accountId)" -ForegroundColor Green
} catch {
    Write-Host "✗ AWS credentials not configured" -ForegroundColor Red
    Write-Host "  Run 'aws configure' to set up credentials" -ForegroundColor Yellow
    exit 1
}

if ([string]::IsNullOrEmpty($LambdaDeploymentBucket)) {
    $LambdaDeploymentBucket = "$StackName-lambda-deployment-$accountId"
}

Write-Host ""
Write-Host "Configuration:" -ForegroundColor Cyan
Write-Host "  Stack Name: $StackName" -ForegroundColor White
Write-Host "  Region: $Region" -ForegroundColor White
Write-Host "  Project Name: $ProjectName" -ForegroundColor White
Write-Host "  Bedrock Model: $BedrockModelId" -ForegroundColor White
Write-Host "  Lambda Deployment Bucket: $LambdaDeploymentBucket" -ForegroundColor White
Write-Host ""

if (-not $SkipBuild) {
    Write-Host "Step 3: Building Lambda functions..." -ForegroundColor Yellow
    Write-Host ""
    
    $scriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
    $buildScript = Join-Path $scriptDir "build.ps1"
    if (Test-Path $buildScript) {
        & $buildScript
        if ($LASTEXITCODE -ne 0) {
            Write-Host "ERROR: Build failed" -ForegroundColor Red
            exit 1
        }
    } else {
        Write-Host "ERROR: build.ps1 not found" -ForegroundColor Red
        exit 1
    }
    
    $queryHandlerJar = Join-Path $scriptDir "lambda\query-handler\target\query-handler-1.0.0.jar"
    $contentHandlerJar = Join-Path $scriptDir "lambda\content-handler\target\content-handler-1.0.0.jar"
    
    if (-not (Test-Path $queryHandlerJar)) {
        Write-Host "ERROR: Query handler JAR not found: $queryHandlerJar" -ForegroundColor Red
        exit 1
    }
    
    if (-not (Test-Path $contentHandlerJar)) {
        Write-Host "ERROR: Content handler JAR not found: $contentHandlerJar" -ForegroundColor Red
        exit 1
    }
    
    Write-Host "✓ Lambda functions built successfully" -ForegroundColor Green
    Write-Host ""
}

Write-Host "Step 4: Creating/verifying S3 bucket for Lambda deployment..." -ForegroundColor Yellow
$bucketExists = aws s3 ls "s3://$LambdaDeploymentBucket" --region $Region 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "  Creating bucket: $LambdaDeploymentBucket" -ForegroundColor Cyan
    aws s3 mb "s3://$LambdaDeploymentBucket" --region $Region
    if ($LASTEXITCODE -ne 0) {
        Write-Host "ERROR: Failed to create S3 bucket" -ForegroundColor Red
        exit 1
    }
    Write-Host "✓ Bucket created" -ForegroundColor Green
} else {
    Write-Host "✓ Bucket already exists" -ForegroundColor Green
}
Write-Host ""

Write-Host "Step 5: Uploading Lambda packages to S3..." -ForegroundColor Yellow
$scriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
$queryHandlerJar = Join-Path $scriptDir "lambda\query-handler\target\query-handler-1.0.0.jar"
$contentHandlerJar = Join-Path $scriptDir "lambda\content-handler\target\content-handler-1.0.0.jar"

Write-Host "  Uploading query-handler..." -ForegroundColor Cyan
aws s3 cp $queryHandlerJar "s3://$LambdaDeploymentBucket/query-handler-1.0.0.jar" --region $Region
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to upload query-handler" -ForegroundColor Red
    exit 1
}

Write-Host "  Uploading content-handler..." -ForegroundColor Cyan
aws s3 cp $contentHandlerJar "s3://$LambdaDeploymentBucket/content-handler-1.0.0.jar" --region $Region
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to upload content-handler" -ForegroundColor Red
    exit 1
}

Write-Host "✓ Lambda packages uploaded" -ForegroundColor Green
Write-Host ""

if (-not $SkipStackDeploy) {
    $stackExists = aws cloudformation describe-stacks --stack-name $StackName --region $Region 2>&1
    
    if ($LASTEXITCODE -eq 0 -and -not $UpdateOnly) {
        Write-Host "WARNING: Stack '$StackName' already exists" -ForegroundColor Yellow
        $response = Read-Host "Do you want to update it? (y/n)"
        if ($response -ne "y" -and $response -ne "Y") {
            Write-Host "Deployment cancelled" -ForegroundColor Yellow
            exit 0
        }
        $UpdateOnly = $true
    }
    
    $scriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
    $templatePath = Join-Path $scriptDir "infrastructure\cloudformation-template.yaml"
    if (-not (Test-Path $templatePath)) {
        Write-Host "ERROR: CloudFormation template not found: $templatePath" -ForegroundColor Red
        exit 1
    }
    
    $templatePathAbsolute = (Resolve-Path $templatePath).Path
    $templatePathUri = "file://$($templatePathAbsolute -replace '\\', '/')"
    
    $stackOperation = if ($UpdateOnly) { "update-stack" } else { "create-stack" }
    if ($UpdateOnly) {
        Write-Host "Step 6: Updating CloudFormation stack..." -ForegroundColor Yellow
    } else {
        Write-Host "Step 6: Deploying CloudFormation stack..." -ForegroundColor Yellow
    }
    
    Write-Host "  This may take 10-15 minutes..." -ForegroundColor Cyan
    
    $cfParams = @(
        "--stack-name", $StackName,
        "--template-body", $templatePathUri,
        "--parameters",
        "ParameterKey=ProjectName,ParameterValue=$ProjectName",
        "ParameterKey=BedrockModelId,ParameterValue=$BedrockModelId",
        "ParameterKey=Region,ParameterValue=$Region",
        "ParameterKey=LambdaDeploymentBucket,ParameterValue=$LambdaDeploymentBucket",
        "--capabilities", "CAPABILITY_NAMED_IAM",
        "--region", $Region
    )
    
    $stackArgs = @("cloudformation", $stackOperation) + $cfParams
    aws @stackArgs
    
    if ($LASTEXITCODE -ne 0) {
        $errorOutput = $Error[0].Exception.Message
        if ($errorOutput -notmatch "No updates are to be performed") {
            Write-Host "ERROR: Failed to deploy/update stack" -ForegroundColor Red
            Write-Host $errorOutput -ForegroundColor Red
            exit 1
        } else {
            Write-Host "  Stack is already up to date" -ForegroundColor Green
        }
    } else {
        Write-Host "✓ Stack deployment initiated" -ForegroundColor Green
    }
    
    Write-Host ""
    Write-Host "  Waiting for stack to complete..." -ForegroundColor Cyan
    if ($UpdateOnly) {
        aws cloudformation wait stack-update-complete --stack-name $StackName --region $Region
    } else {
        aws cloudformation wait stack-create-complete --stack-name $StackName --region $Region
    }
    
    if ($LASTEXITCODE -ne 0) {
        Write-Host "ERROR: Stack deployment failed or timed out" -ForegroundColor Red
        Write-Host "  Check CloudFormation console for details" -ForegroundColor Yellow
        exit 1
    }
    
    Write-Host "✓ Stack deployment completed" -ForegroundColor Green
    Write-Host ""
}

Write-Host "Step 7: Updating Lambda functions with real code..." -ForegroundColor Yellow

$queryFunctionName = "$ProjectName-query-handler"
$contentFunctionName = "$ProjectName-content-handler"

Write-Host "  Updating query-handler..." -ForegroundColor Cyan
aws lambda update-function-code `
    --function-name $queryFunctionName `
    --s3-bucket $LambdaDeploymentBucket `
    --s3-key "query-handler-1.0.0.jar" `
    --region $Region | Out-Null

if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to update query-handler" -ForegroundColor Red
    exit 1
}

Write-Host "  Updating content-handler..." -ForegroundColor Cyan
aws lambda update-function-code `
    --function-name $contentFunctionName `
    --s3-bucket $LambdaDeploymentBucket `
    --s3-key "content-handler-1.0.0.jar" `
    --region $Region | Out-Null

if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to update content-handler" -ForegroundColor Red
    exit 1
}

Write-Host "✓ Lambda functions updated" -ForegroundColor Green
Write-Host ""

Write-Host "Step 8: Retrieving stack outputs..." -ForegroundColor Yellow
$outputs = aws cloudformation describe-stacks `
    --stack-name $StackName `
    --region $Region `
    --query 'Stacks[0].Outputs' `
    --output json | ConvertFrom-Json

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "Deployment completed successfully!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""

$apiUrl = ($outputs | Where-Object { $_.OutputKey -eq "ApiGatewayUrl" }).OutputValue
$kbId = ($outputs | Where-Object { $_.OutputKey -eq "KnowledgeBaseId" }).OutputValue
$kbBucket = ($outputs | Where-Object { $_.OutputKey -eq "KnowledgeBaseBucketName" }).OutputValue

Write-Host "Stack Outputs:" -ForegroundColor Cyan
Write-Host "  API Gateway URL: $apiUrl" -ForegroundColor White
Write-Host "  Knowledge Base ID: $kbId" -ForegroundColor White
Write-Host "  Knowledge Base Bucket: $kbBucket" -ForegroundColor White
Write-Host ""

Write-Host "Next Steps:" -ForegroundColor Yellow
Write-Host "  1. Update frontend with API Gateway URL: $apiUrl" -ForegroundColor White
Write-Host "  2. Upload documents to knowledge base bucket: $kbBucket" -ForegroundColor White
Write-Host "  3. Sync knowledge base (use frontend or API)" -ForegroundColor White
Write-Host "  4. Test the application" -ForegroundColor White
Write-Host ""
Write-Host "See KNOWLEDGE_BASE_SETUP.md for knowledge base configuration details" -ForegroundColor Cyan
Write-Host ""

