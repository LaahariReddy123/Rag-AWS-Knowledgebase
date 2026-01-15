# Verification script to check project structure

Write-Host "Verifying E-Learning Project Structure..." -ForegroundColor Green
Write-Host ""

$errors = 0
$warnings = 0

function Check-File {
    param($path, $description)
    if (Test-Path $path) {
        Write-Host "✓ $description" -ForegroundColor Green
        return $true
    } else {
        Write-Host "✗ $description - MISSING" -ForegroundColor Red
        $script:errors++
        return $false
    }
}

function Check-Directory {
    param($path, $description)
    if (Test-Path $path -PathType Container) {
        Write-Host "✓ $description" -ForegroundColor Green
        return $true
    } else {
        Write-Host "✗ $description - MISSING" -ForegroundColor Red
        $script:errors++
        return $false
    }
}

Write-Host "=== Documentation ===" -ForegroundColor Cyan
Check-File "README.md" "README.md"
Check-File "DEPLOYMENT.md" "DEPLOYMENT.md"
Check-File "KNOWLEDGE_BASE_SETUP.md" "KNOWLEDGE_BASE_SETUP.md"
Write-Host ""

Write-Host "=== Infrastructure ===" -ForegroundColor Cyan
Check-File "infrastructure\cloudformation-template.yaml" "CloudFormation template"
Write-Host ""

Write-Host "=== Frontend ===" -ForegroundColor Cyan
Check-File "frontend\index.html" "Frontend index.html"
Check-File "frontend\styles.css" "Frontend styles.css"
Check-File "frontend\app.js" "Frontend app.js"
Check-File "frontend\api-client.js" "Frontend api-client.js"
Check-File "frontend\chat.js" "Frontend chat.js"
Check-File "frontend\content-manager.js" "Frontend content-manager.js"
Write-Host ""

Write-Host "=== Lambda Common Library ===" -ForegroundColor Cyan
Check-File "lambda\common\pom.xml" "Common library pom.xml"
Check-File "lambda\common\src\main\java\com\elearning\BedrockClient.java" "BedrockClient.java"
Check-File "lambda\common\src\main\java\com\elearning\ApiResponse.java" "ApiResponse.java"
Check-File "lambda\common\src\main\java\com\elearning\JsonUtils.java" "JsonUtils.java"
Write-Host ""

Write-Host "=== Lambda Query Handler ===" -ForegroundColor Cyan
Check-File "lambda\query-handler\pom.xml" "Query handler pom.xml"
Check-File "lambda\query-handler\README.md" "Query handler README.md"
Check-File "lambda\query-handler\src\main\java\com\elearning\QueryHandler.java" "QueryHandler.java"
Write-Host ""

Write-Host "=== Lambda Content Handler ===" -ForegroundColor Cyan
Check-File "lambda\content-handler\pom.xml" "Content handler pom.xml"
Check-File "lambda\content-handler\README.md" "Content handler README.md"
Check-File "lambda\content-handler\src\main\java\com\elearning\ContentHandler.java" "ContentHandler.java"
Write-Host ""

Write-Host "=== Build Scripts ===" -ForegroundColor Cyan
Check-File "build.ps1" "Windows build script"
Check-File "build.sh" "Unix build script"
Check-File "verify-structure.ps1" "Verification script"
Write-Host ""

Write-Host "========================================" -ForegroundColor Cyan
if ($errors -eq 0) {
    Write-Host "✓ All files verified successfully!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Project structure is complete and ready for deployment." -ForegroundColor Green
} else {
    Write-Host "✗ Found $errors error(s)" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please fix the missing files before proceeding." -ForegroundColor Yellow
}
Write-Host "========================================" -ForegroundColor Cyan

exit $errors

