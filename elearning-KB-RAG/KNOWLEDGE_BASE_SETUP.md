# Knowledge Base Setup Guide

This guide explains how to configure and manage the Amazon Bedrock Knowledge Base for the e-learning application.

## Overview

The Knowledge Base is automatically created by the CloudFormation template with:
- **Vector Store**: OpenSearch Serverless collection
- **Embedding Model**: Amazon Titan Embeddings
- **Data Source**: S3 bucket for document storage
- **Retrieval Model**: Claude 3 Sonnet (configurable)

## Initial Setup

The CloudFormation template creates the knowledge base infrastructure, but you need to:

1. Upload documents to the S3 bucket
2. Trigger a sync job to index the documents
3. Wait for indexing to complete

## Supported Document Formats

The Bedrock Knowledge Base supports:
- PDF files (.pdf)
- Text files (.txt)
- Microsoft Word documents (.doc, .docx)
- Microsoft PowerPoint (.ppt, .pptx)
- HTML files (.html)
- Markdown files (.md)
- CSV files (.csv)

## Uploading Documents

### Using AWS CLI

```bash
aws s3 cp your-document.pdf s3://elearning-app-kb-data-ACCOUNT-ID/ \
  --region us-east-1
```

### Using AWS Console

1. Go to S3 Console
2. Navigate to the knowledge base bucket (named `elearning-app-kb-data-ACCOUNT-ID`)
3. Click "Upload"
4. Select your documents
5. Click "Upload"

### Using the Frontend Application

1. Open the Content Management tab
2. Click "Upload Content"
3. Enter a file name
4. Paste base64-encoded content or plain text
5. Click "Upload"

## Syncing the Knowledge Base

After uploading documents, you must sync the knowledge base to index them.

### Using the Frontend

1. Go to Content Management tab
2. Click "Sync Knowledge Base"
3. Wait for confirmation

### Using API

```bash
curl -X POST https://YOUR-API-GATEWAY-URL/prod/sync \
  -H "Content-Type: application/json"
```

### Using AWS Console

1. Go to Amazon Bedrock > Knowledge Bases
2. Select your knowledge base
3. Click "Sync" or "Start ingestion job"
4. Monitor the sync status

## Monitoring Sync Status

### Via AWS Console

1. Go to Amazon Bedrock > Knowledge Bases
2. Select your knowledge base
3. View the "Data source sync status" section
4. Check recent ingestion jobs

### Via API

The sync endpoint returns an ingestion job ID. You can check its status using the AWS CLI:

```bash
aws bedrock get-ingestion-job \
  --knowledge-base-id YOUR-KB-ID \
  --data-source-id YOUR-DATA-SOURCE-ID \
  --ingestion-job-id JOB-ID \
  --region us-east-1
```

## Document Organization

### Best Practices

1. **Use Descriptive Filenames**: Clear, descriptive names help identify content
2. **Organize by Topic**: Use folders or prefixes (e.g., `module1/`, `module2/`)
3. **Keep Documents Focused**: Smaller, focused documents often yield better results
4. **Include Metadata**: Consider adding metadata in filenames (e.g., `course-intro-2024.pdf`)

### Folder Structure Example

```
s3://bucket/
├── module1/
│   ├── introduction.pdf
│   ├── lesson1.pdf
│   └── lesson2.pdf
├── module2/
│   ├── advanced-topics.pdf
│   └── exercises.pdf
└── resources/
    ├── glossary.pdf
    └── references.pdf
```

## Updating Documents

When you update a document:

1. Upload the new version to S3 (same filename or new)
2. Trigger a sync job
3. The knowledge base will re-index the updated content

## Deleting Documents

1. Delete the file from S3
2. Trigger a sync job
3. The knowledge base will remove the document from the index

Note: Deletion may take some time to propagate through the system.

## Query Optimization

### Improving Query Results

1. **Use Clear Questions**: Specific questions yield better answers
2. **Include Context**: Reference specific topics or modules when possible
3. **Review Sources**: Check source documents to verify answers

### Query Examples

**Good:**
- "What are the key concepts in machine learning?"
- "Explain the difference between supervised and unsupervised learning"
- "What is covered in module 2 lesson 3?"

**Less Effective:**
- "Tell me everything"
- "What is this?"
- "Help"

## Troubleshooting

### Documents Not Appearing in Results

1. **Check Sync Status**: Ensure sync job completed successfully
2. **Verify Document Format**: Ensure document is in a supported format
3. **Check File Size**: Very large files may take longer to process
4. **Review CloudWatch Logs**: Check for ingestion errors

### Poor Query Results

1. **Document Quality**: Ensure documents are well-structured and clear
2. **Relevance**: Verify documents contain relevant information
3. **Sync Status**: Ensure all documents are properly indexed
4. **Query Wording**: Try rephrasing questions

### Sync Job Fails

1. **Check IAM Permissions**: Verify Bedrock service role has S3 access
2. **Verify S3 Bucket Policy**: Ensure Bedrock can access the bucket
3. **Check Document Format**: Some formats may not be supported
4. **Review Error Messages**: Check CloudWatch logs for details

## Advanced Configuration

### Changing the Embedding Model

Edit the CloudFormation template:

```yaml
EmbeddingModelArn: arn:aws:bedrock:us-east-1::foundation-model/amazon.titan-embed-text-v1
```

Available models:
- `amazon.titan-embed-text-v1` (default)
- Other Bedrock embedding models as available

### Changing the Retrieval Model

The query Lambda reads the `MODEL_ID` environment variable (set via the `-BedrockModelId` deployment parameter). To switch models, redeploy with a different value:

```powershell
.\deploy.ps1 -BedrockModelId "anthropic.claude-3-haiku-20240307-v1:0"
```

Available models include:
- `anthropic.claude-3-haiku-20240307-v1:0` (default)
- `anthropic.claude-3-haiku-20240307-v1:0`
- `anthropic.claude-3-sonnet-20240229-v1:0`
- `anthropic.claude-3-opus-20240229-v1:0`
- Other Bedrock models as they become available

> Ensure that your AWS account (and the Lambda execution role) is subscribed to any third-party model you select in AWS Marketplace and has permission to perform `aws-marketplace:ViewSubscriptions` and `aws-marketplace:Subscribe`.

### Adjusting Retrieval Parameters

In `BedrockClient.java`, modify:

```java
.numberOfResults(5)  // Number of results to retrieve
.overrideSearchType("HYBRID")  // HYBRID, SEMANTIC, or VECTOR
```

## Cost Considerations

- **OpenSearch Serverless**: Charged per OCU (OpenSearch Compute Unit)
- **Bedrock API Calls**: Charged per query and per token
- **S3 Storage**: Standard S3 pricing
- **Data Transfer**: Standard AWS data transfer pricing

Monitor costs via AWS Cost Explorer and set up billing alerts.

## Security

- Documents in S3 are private by default
- Bedrock service role has read-only access to S3
- OpenSearch Serverless collection is private
- API Gateway enforces CORS and can be secured with API keys

## Next Steps

- Upload your course materials
- Test queries to verify knowledge base is working
- Monitor sync jobs and query performance
- Optimize document organization based on usage patterns

