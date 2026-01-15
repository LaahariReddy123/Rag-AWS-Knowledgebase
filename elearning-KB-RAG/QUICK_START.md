# Quick Start Guide

This guide provides a streamlined way to deploy and set up the e-learning application.

## Prerequisites

Before starting, ensure you have:

1. **AWS Account** with appropriate permissions
2. **AWS CLI** installed and configured (`aws configure`)
3. **Java 17 JDK** installed
4. **Maven 3.6+** installed

Verify prerequisites:
```powershell
aws --version
java -version
mvn -version
```

## Quick Deployment

### Option 1: Automated Deployment (Recommended)

Use the automated deployment script:

```powershell
.\deploy.ps1
```

This script will:
1. Check prerequisites
2. Build all Lambda functions
3. Create S3 bucket for Lambda deployment
4. Upload Lambda packages
5. Deploy CloudFormation stack
6. Update Lambda functions with real code
7. Display stack outputs

### Option 2: Manual Deployment

Follow the detailed steps in [DEPLOYMENT.md](DEPLOYMENT.md).

## Customizing Deployment

You can customize the deployment with parameters:

```powershell
.\deploy.ps1 `
    -StackName "my-elearning-app" `
    -Region "us-west-2" `
    -ProjectName "my-app" `
    -BedrockModelId "anthropic.claude-3-haiku-20240307-v1:0"
```

### Available Parameters

- `-StackName`: CloudFormation stack name (default: `elearning-app`)
- `-Region`: AWS region (default: `us-east-1`)
- `-ProjectName`: Project name prefix (default: `elearning-app`)
- `-BedrockModelId`: Bedrock model ID for answering queries (default: `anthropic.claude-3-haiku-20240307-v1:0`)
- `-LambdaDeploymentBucket`: S3 bucket for Lambda packages (auto-generated if not specified)
- `-SkipBuild`: Skip building Lambda functions
- `-SkipStackDeploy`: Skip CloudFormation deployment
- `-UpdateOnly`: Update existing stack instead of creating new one

> **Note:** Anthropic Claude models require an approved AWS Marketplace subscription and IAM permissions (`aws-marketplace:ViewSubscriptions`, `aws-marketplace:Subscribe`) for the Lambda role. Complete that setup or override `-BedrockModelId` with another supported model you have access to.

## Knowledge Base Setup

After deployment, set up your knowledge base:

### 1. Upload Documents

```powershell
.\setup-knowledge-base.ps1 -DocumentPath "path/to/your/document.pdf"
```

### 2. Sync Knowledge Base

```powershell
.\setup-knowledge-base.ps1 -SyncOnly
```

### 3. Check Status

```powershell
.\setup-knowledge-base.ps1 -GetStatus
```

### 4. List Documents

```powershell
.\setup-knowledge-base.ps1 -ListDocuments
```

## Configure Frontend

After deployment, you'll receive an API Gateway URL. Update the frontend:

1. Open `frontend/index.html` in a browser
2. Enter the API Gateway URL when prompted
3. Or manually set it in `frontend/api-client.js`:

```javascript
apiClient.setApiUrl('https://YOUR-API-GATEWAY-URL/prod');
```

## Testing the Application

1. **Upload Content**: Go to Content Management tab and upload a document
2. **Sync Knowledge Base**: Click "Sync Knowledge Base" button
3. **Ask Questions**: Switch to Q&A Chat tab and ask questions about your content

## Troubleshooting

### Deployment Fails

- Check AWS credentials: `aws sts get-caller-identity`
- Verify IAM permissions for CloudFormation, Lambda, S3, Bedrock
- Check CloudFormation console for detailed error messages

### Lambda Functions Not Working

- Verify Lambda functions were updated: Check CloudWatch Logs
- Ensure environment variables are set correctly
- Check IAM role permissions

### Knowledge Base Not Responding

- Verify documents are uploaded to S3 bucket
- Check sync job status: `.\setup-knowledge-base.ps1 -GetStatus`
- Ensure Bedrock model is available in your region

### API Gateway Returns Errors

- Check Lambda function logs in CloudWatch
- Verify CORS configuration
- Ensure API Gateway deployment is complete

## Next Steps

- See [DEPLOYMENT.md](DEPLOYMENT.md) for detailed deployment instructions
- See [KNOWLEDGE_BASE_SETUP.md](KNOWLEDGE_BASE_SETUP.md) for knowledge base configuration
- Review [README.md](README.md) for application architecture and features

## Cleanup

To delete all resources:

```powershell
aws cloudformation delete-stack --stack-name elearning-app --region us-east-1
```

Note: This will delete all resources including S3 buckets (if empty).

