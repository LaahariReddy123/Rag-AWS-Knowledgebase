# Build script for E-Learning Lambda Functions
# Requires: Java 17 JDK, Maven 3.6+

Write-Host "Building E-Learning Lambda Functions..." -ForegroundColor Green
Write-Host ""

$ErrorActionPreference = "Stop"

# Check if Maven is available
try {
    $mvnVersion = mvn -version 2>&1
    Write-Host "Maven found: $($mvnVersion[0])" -ForegroundColor Cyan
} catch {
    Write-Host "ERROR: Maven is not installed or not in PATH" -ForegroundColor Red
    Write-Host "Please install Maven from https://maven.apache.org/download.cgi" -ForegroundColor Yellow
    exit 1
}

# Check if Java is available
try {
    $javaVersion = java -version 2>&1
    Write-Host "Java found: $($javaVersion[0])" -ForegroundColor Cyan
} catch {
    Write-Host "ERROR: Java is not installed or not in PATH" -ForegroundColor Red
    Write-Host "Please install Java 17 JDK" -ForegroundColor Yellow
    exit 1
}

Write-Host ""
Write-Host "Step 1: Building common library..." -ForegroundColor Yellow
Set-Location "lambda\common"
mvn clean install
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to build common library" -ForegroundColor Red
    exit 1
}
Set-Location ..\..
Write-Host "✓ Common library built successfully" -ForegroundColor Green
Write-Host ""

Write-Host "Step 2: Building query handler..." -ForegroundColor Yellow
Set-Location "lambda\query-handler"
mvn clean package
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to build query handler" -ForegroundColor Red
    exit 1
}
Set-Location ..\..
Write-Host "✓ Query handler built successfully" -ForegroundColor Green
Write-Host ""

Write-Host "Step 3: Building content handler..." -ForegroundColor Yellow
Set-Location "lambda\content-handler"
mvn clean package
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to build content handler" -ForegroundColor Red
    exit 1
}
Set-Location ..\..
Write-Host "✓ Content handler built successfully" -ForegroundColor Green
Write-Host ""

Write-Host "========================================" -ForegroundColor Green
Write-Host "Build completed successfully!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
Write-Host "JAR files created:" -ForegroundColor Cyan
Write-Host "  - lambda\common\target\common-1.0.0.jar" -ForegroundColor White
Write-Host "  - lambda\query-handler\target\query-handler-1.0.0.jar" -ForegroundColor White
Write-Host "  - lambda\content-handler\target\content-handler-1.0.0.jar" -ForegroundColor White
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "  1. Upload JAR files to S3 for Lambda deployment" -ForegroundColor White
Write-Host "  2. Deploy CloudFormation stack (see DEPLOYMENT.md)" -ForegroundColor White
Write-Host "  3. Update Lambda functions with the JAR files" -ForegroundColor White

