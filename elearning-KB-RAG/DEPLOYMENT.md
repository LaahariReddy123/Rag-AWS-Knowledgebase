# Deployment Guide

This guide walks you through deploying the e-learning application with Amazon Bedrock Knowledge Base.

## Prerequisites

1. AWS Account with appropriate permissions
2. AWS CLI installed and configured
3. Java 17 JDK installed
4. Maven 3.6+ installed
5. AWS credentials configured (via `aws configure` or environment variables)

## Step 1: Prepare S3 Bucket for Lambda Deployment

Create an S3 bucket to store Lambda deployment packages:

```bash
aws s3 mb s3://your-lambda-deployment-bucket --region us-east-1
```

## Step 2: Build Lambda Functions

### Build Common Library

```bash
cd AWS/elearning/lambda/common
mvn clean package
```

This creates `target/common-1.0.0.jar`.

### Build Query Handler

```bash
cd AWS/elearning/lambda/query-handler
mvn clean package
```

This creates `target/query-handler-1.0.0.jar`.

### Build Content Handler

```bash
cd AWS/elearning/lambda/content-handler
mvn clean package
```

This creates `target/content-handler-1.0.0.jar`.

## Step 3: Upload Lambda Packages to S3

Upload the JAR files to your deployment bucket:

```bash
aws s3 cp lambda/query-handler/target/query-handler-1.0.0.jar s3://your-lambda-deployment-bucket/
aws s3 cp lambda/content-handler/target/content-handler-1.0.0.jar s3://your-lambda-deployment-bucket/
```

## Step 4: Update CloudFormation Template

Before deploying, you may need to update the CloudFormation template:

1. Open `infrastructure/cloudformation-template.yaml`
2. Update the Lambda function `Code` sections to reference your S3 bucket:

```yaml
Code:
  S3Bucket: your-lambda-deployment-bucket
  S3Key: query-handler-1.0.0.jar
```

Alternatively, you can deploy the Lambda functions separately and update the template to reference existing functions.

## Step 5: Deploy CloudFormation Stack

Deploy the CloudFormation stack:

```bash
cd AWS/elearning/infrastructure
aws cloudformation create-stack \
  --stack-name elearning-app \
  --template-body file://cloudformation-template.yaml \
  --parameters ParameterKey=ProjectName,ParameterValue=elearning-app \
               ParameterKey=BedrockModelId,ParameterValue=anthropic.claude-3-haiku-20240307-v1:0 \
               ParameterKey=Region,ParameterValue=us-east-1 \
  --capabilities CAPABILITY_NAMED_IAM \
  --region us-east-1
```

> **Model access reminder:** The default `BedrockModelId` (`anthropic.claude-3-haiku-20240307-v1:0`) requires that your AWS account and Lambda role have permission to perform `aws-marketplace:ViewSubscriptions` and `aws-marketplace:Subscribe`, and that you have accepted the model in AWS Marketplace.

Wait for the stack to complete (this may take 10-15 minutes):

```bash
aws cloudformation wait stack-create-complete \
  --stack-name elearning-app \
  --region us-east-1
```

## Step 6: Get Stack Outputs

Retrieve important values from the stack outputs:

```bash
aws cloudformation describe-stacks \
  --stack-name elearning-app \
  --region us-east-1 \
  --query 'Stacks[0].Outputs'
```

Note down:
- `ApiGatewayUrl`: Your API Gateway endpoint URL
- `KnowledgeBaseId`: Bedrock Knowledge Base ID
- `KnowledgeBaseBucketName`: S3 bucket for knowledge base data

## Step 7: Update Lambda Functions with Real Code

The CloudFormation template creates Lambda functions with placeholder code. You need to update them:

### Update Query Handler

```bash
aws lambda update-function-code \
  --function-name elearning-app-query-handler \
  --zip-file fileb://lambda/query-handler/target/query-handler-1.0.0.jar \
  --region us-east-1
```

### Update Content Handler

```bash
aws lambda update-function-code \
  --function-name elearning-app-content-handler \
  --zip-file fileb://lambda/content-handler/target/content-handler-1.0.0.jar \
  --region us-east-1
```

## Step 8: Configure Knowledge Base Data Source

1. Go to AWS Console > Amazon Bedrock > Knowledge Bases
2. Find your knowledge base (named `elearning-app-knowledge-base`)
3. Verify the data source is configured correctly
4. The S3 bucket should be automatically configured

## Step 9: Upload Sample Documents

Upload documents to the knowledge base S3 bucket:

```bash
aws s3 cp your-document.pdf s3://elearning-app-kb-data-ACCOUNT-ID/ \
  --region us-east-1
```

Replace `ACCOUNT-ID` with your AWS account ID.

## Step 10: Sync Knowledge Base

Trigger a knowledge base sync via the API:

```bash
curl -X POST https://YOUR-API-GATEWAY-URL/prod/sync \
  -H "Content-Type: application/json"
```

Or use the frontend application's "Sync Knowledge Base" button.

## Step 11: Configure Frontend

1. Open `frontend/index.html` in a text editor
2. The frontend will prompt for the API Gateway URL on first load
3. Alternatively, you can set it programmatically in `api-client.js`:

```javascript
apiClient.setApiUrl('https://YOUR-API-GATEWAY-URL/prod');
```

## Step 12: Test the Application

1. Open `frontend/index.html` in a web browser
2. Enter your API Gateway URL when prompted
3. Try uploading a document in the Content Management tab
4. Sync the knowledge base
5. Switch to the Q&A Chat tab and ask a question

## Troubleshooting

### CloudFormation Stack Creation Fails

- Check IAM permissions
- Verify S3 bucket names are globally unique
- Check CloudFormation events for specific errors

### Lambda Functions Not Working

- Verify environment variables are set
- Check CloudWatch Logs for errors
- Ensure Lambda execution role has correct permissions

### API Gateway Returns 500 Errors

- Check Lambda function logs in CloudWatch
- Verify Lambda function code is updated
- Check API Gateway integration configuration

### Knowledge Base Not Responding

- Verify documents are uploaded to S3
- Check knowledge base sync status
- Ensure Bedrock model is available in your region

## Updating the Stack

To update the stack:

```bash
aws cloudformation update-stack \
  --stack-name elearning-app \
  --template-body file://cloudformation-template.yaml \
  --parameters ParameterKey=ProjectName,ParameterValue=elearning-app \
               ParameterKey=BedrockModelId,ParameterValue=anthropic.claude-3-haiku-20240307-v1:0 \
               ParameterKey=Region,ParameterValue=us-east-1 \
  --capabilities CAPABILITY_NAMED_IAM \
  --region us-east-1
```

## Cleanup

To delete all resources:

```bash
aws cloudformation delete-stack \
  --stack-name elearning-app \
  --region us-east-1
```

Note: This will delete all resources created by the stack, including S3 buckets (if empty).

## Next Steps

- See [KNOWLEDGE_BASE_SETUP.md](KNOWLEDGE_BASE_SETUP.md) for detailed knowledge base configuration
- Review [README.md](README.md) for application usage
- Customize the frontend styling and features as needed

