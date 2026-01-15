# Knowledge Base Setup Script
# This script helps with knowledge base setup tasks described in KNOWLEDGE_BASE_SETUP.md

param(
    [string]$StackName = "elearning-app",
    [string]$Region = "us-east-1",
    [string]$DocumentPath = "",
    [switch]$SyncOnly = $false,
    [switch]$ListDocuments = $false,
    [switch]$GetStatus = $false
)

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Knowledge Base Setup" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

function Test-Prerequisite {
    param([string]$Command, [string]$Name)
    
    try {
        $null = Get-Command $Command -ErrorAction Stop
        return $true
    } catch {
        Write-Host "✗ $Name not found" -ForegroundColor Red
        return $false
    }
}

if (-not (Test-Prerequisite "aws" "AWS CLI")) {
    Write-Host "ERROR: AWS CLI not found" -ForegroundColor Red
    exit 1
}

Write-Host "Retrieving stack information..." -ForegroundColor Yellow
$outputs = aws cloudformation describe-stacks `
    --stack-name $StackName `
    --region $Region `
    --query 'Stacks[0].Outputs' `
    --output json 2>&1

if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Stack '$StackName' not found" -ForegroundColor Red
    Write-Host "  Make sure the stack is deployed first" -ForegroundColor Yellow
    exit 1
}

$outputsObj = $outputs | ConvertFrom-Json
$kbBucket = ($outputsObj | Where-Object { $_.OutputKey -eq "KnowledgeBaseBucketName" }).OutputValue
$kbId = ($outputsObj | Where-Object { $_.OutputKey -eq "KnowledgeBaseId" }).OutputValue
$apiUrl = ($outputsObj | Where-Object { $_.OutputKey -eq "ApiGatewayUrl" }).OutputValue

if ([string]::IsNullOrEmpty($kbBucket) -or [string]::IsNullOrEmpty($kbId)) {
    Write-Host "ERROR: Could not retrieve knowledge base information from stack" -ForegroundColor Red
    exit 1
}

Write-Host "✓ Knowledge Base Bucket: $kbBucket" -ForegroundColor Green
Write-Host "✓ Knowledge Base ID: $kbId" -ForegroundColor Green
Write-Host "✓ API Gateway URL: $apiUrl" -ForegroundColor Green
Write-Host ""

if ($ListDocuments) {
    Write-Host "Listing documents in knowledge base bucket..." -ForegroundColor Yellow
    aws s3 ls "s3://$kbBucket/" --region $Region --recursive
    Write-Host ""
    exit 0
}

if ($GetStatus) {
    Write-Host "Retrieving knowledge base information..." -ForegroundColor Yellow
    
    $kbInfo = aws bedrock-agent get-knowledge-base `
        --knowledge-base-id $kbId `
        --region $Region `
        --output json 2>&1 | ConvertFrom-Json
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host ""
        Write-Host "Knowledge Base Status:" -ForegroundColor Cyan
        Write-Host "  Name: $($kbInfo.knowledgeBase.name)" -ForegroundColor White
        Write-Host "  Status: $($kbInfo.knowledgeBase.status)" -ForegroundColor White
        Write-Host "  Created: $($kbInfo.knowledgeBase.createdAt)" -ForegroundColor White
        Write-Host ""
        
        Write-Host "Checking recent ingestion jobs..." -ForegroundColor Yellow
        
        $dataSources = aws bedrock-agent list-data-sources `
            --knowledge-base-id $kbId `
            --region $Region `
            --max-results 10 `
            --output json 2>&1 | ConvertFrom-Json
        
        if ($LASTEXITCODE -ne 0 -or -not $dataSources.dataSourceSummaries) {
            Write-Host "  Warning: Unable to retrieve data sources for knowledge base" -ForegroundColor Yellow
            exit 0
        }
        
        $dataSourceId = $dataSources.dataSourceSummaries[0].dataSourceId
        
        $jobs = aws bedrock-agent list-ingestion-jobs `
            --knowledge-base-id $kbId `
            --data-source-id $dataSourceId `
            --region $Region `
            --max-results 5 `
            --output json 2>&1 | ConvertFrom-Json
        
        if ($LASTEXITCODE -eq 0 -and $jobs.ingestionJobSummaries) {
            Write-Host ""
            Write-Host "Recent Ingestion Jobs:" -ForegroundColor Cyan
            foreach ($job in $jobs.ingestionJobSummaries) {
                $statusColor = if ($job.status -eq "COMPLETE") { "Green" } elseif ($job.status -eq "FAILED") { "Red" } else { "Yellow" }
                Write-Host "  Job ID: $($job.ingestionJobId)" -ForegroundColor White
                Write-Host "    Status: $($job.status)" -ForegroundColor $statusColor
                Write-Host "    Started: $($job.startedAt)" -ForegroundColor White
                if ($job.status -eq "COMPLETE") {
                    Write-Host "    Completed: $($job.updatedAt)" -ForegroundColor White
                }
                Write-Host ""
            }
        }
    } else {
        Write-Host "ERROR: Could not retrieve knowledge base information" -ForegroundColor Red
        exit 1
    }
    exit 0
}

if ($SyncOnly) {
    Write-Host "Syncing knowledge base..." -ForegroundColor Yellow
    Write-Host "  Using API endpoint: $apiUrl/sync" -ForegroundColor Cyan
    
    try {
        $response = Invoke-RestMethod -Uri "$apiUrl/sync" -Method Post -ContentType "application/json"
        Write-Host "✓ Sync job started" -ForegroundColor Green
        Write-Host "  Response: $($response | ConvertTo-Json -Compress)" -ForegroundColor White
        Write-Host ""
        Write-Host "Note: Sync jobs may take several minutes to complete" -ForegroundColor Yellow
        Write-Host "  Use -GetStatus to check sync status" -ForegroundColor Yellow
    } catch {
        Write-Host "ERROR: Failed to trigger sync" -ForegroundColor Red
        Write-Host $_.Exception.Message -ForegroundColor Red
        exit 1
    }
    exit 0
}

if (-not [string]::IsNullOrEmpty($DocumentPath)) {
    if (-not (Test-Path $DocumentPath)) {
        Write-Host "ERROR: Document not found: $DocumentPath" -ForegroundColor Red
        exit 1
    }
    
    $fileName = Split-Path $DocumentPath -Leaf
    Write-Host "Uploading document: $fileName" -ForegroundColor Yellow
    Write-Host "  To bucket: $kbBucket" -ForegroundColor Cyan
    
    aws s3 cp $DocumentPath "s3://$kbBucket/$fileName" --region $Region
    
    if ($LASTEXITCODE -ne 0) {
        Write-Host "ERROR: Failed to upload document" -ForegroundColor Red
        exit 1
    }
    
    Write-Host "✓ Document uploaded successfully" -ForegroundColor Green
    Write-Host ""
    Write-Host "Next: Sync the knowledge base to index the document" -ForegroundColor Yellow
    Write-Host "  Run: .\setup-knowledge-base.ps1 -SyncOnly" -ForegroundColor White
    Write-Host ""
    exit 0
}

Write-Host "Usage:" -ForegroundColor Cyan
Write-Host "  Upload document:" -ForegroundColor White
Write-Host "    .\setup-knowledge-base.ps1 -DocumentPath 'path/to/document.pdf'" -ForegroundColor Gray
Write-Host ""
Write-Host "  Sync knowledge base:" -ForegroundColor White
Write-Host "    .\setup-knowledge-base.ps1 -SyncOnly" -ForegroundColor Gray
Write-Host ""
Write-Host "  List documents:" -ForegroundColor White
Write-Host "    .\setup-knowledge-base.ps1 -ListDocuments" -ForegroundColor Gray
Write-Host ""
Write-Host "  Check status:" -ForegroundColor White
Write-Host "    .\setup-knowledge-base.ps1 -GetStatus" -ForegroundColor Gray
Write-Host ""
Write-Host "Current Configuration:" -ForegroundColor Cyan
Write-Host "  Stack Name: $StackName" -ForegroundColor White
Write-Host "  Region: $Region" -ForegroundColor White
Write-Host "  Knowledge Base Bucket: $kbBucket" -ForegroundColor White
Write-Host "  Knowledge Base ID: $kbId" -ForegroundColor White
Write-Host ""

