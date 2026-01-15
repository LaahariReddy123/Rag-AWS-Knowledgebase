#!/bin/bash
# Build script for E-Learning Lambda Functions
# Requires: Java 17 JDK, Maven 3.6+

set -e

echo "Building E-Learning Lambda Functions..."
echo ""

# Check if Maven is available
if ! command -v mvn &> /dev/null; then
    echo "ERROR: Maven is not installed or not in PATH"
    echo "Please install Maven from https://maven.apache.org/download.cgi"
    exit 1
fi

# Check if Java is available
if ! command -v java &> /dev/null; then
    echo "ERROR: Java is not installed or not in PATH"
    echo "Please install Java 17 JDK"
    exit 1
fi

echo "Maven found: $(mvn -version | head -n 1)"
echo "Java found: $(java -version 2>&1 | head -n 1)"
echo ""

echo "Step 1: Building common library..."
cd lambda/common
mvn clean package
cd ../..
echo "✓ Common library built successfully"
echo ""

echo "Step 2: Building query handler..."
cd lambda/query-handler
mvn clean package
cd ../..
echo "✓ Query handler built successfully"
echo ""

echo "Step 3: Building content handler..."
cd lambda/content-handler
mvn clean package
cd ../..
echo "✓ Content handler built successfully"
echo ""

echo "========================================"
echo "Build completed successfully!"
echo "========================================"
echo ""
echo "JAR files created:"
echo "  - lambda/common/target/common-1.0.0.jar"
echo "  - lambda/query-handler/target/query-handler-1.0.0.jar"
echo "  - lambda/content-handler/target/content-handler-1.0.0.jar"
echo ""
echo "Next steps:"
echo "  1. Upload JAR files to S3 for Lambda deployment"
echo "  2. Deploy CloudFormation stack (see DEPLOYMENT.md)"
echo "  3. Update Lambda functions with the JAR files"

