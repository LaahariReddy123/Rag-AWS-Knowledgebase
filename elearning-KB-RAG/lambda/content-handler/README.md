# Content Handler Lambda Function

This Lambda function handles content management operations including CRUD operations for course content and knowledge base synchronization.

## Building

1. First, build the common library:
```bash
cd ../common
mvn clean package
```

2. Then build this function:
```bash
cd ../content-handler
mvn clean package
```

The JAR file will be created in the `target` directory.

## Deployment

Upload the JAR file from `target/content-handler-1.0.0.jar` to AWS Lambda, or use the CloudFormation template which will deploy it automatically.

## Environment Variables

- `KNOWLEDGE_BASE_ID`: The Bedrock Knowledge Base ID
- `S3_BUCKET`: S3 bucket name for storing content
- `REGION`: AWS region (defaults to us-east-1)

## API Endpoints

### GET /content
List all content files in the S3 bucket.

**Response:**
```json
[
  {
    "id": "document.pdf",
    "name": "document.pdf",
    "size": 1024,
    "lastModified": "2024-01-01T00:00:00Z",
    "url": "s3://bucket/document.pdf"
  }
]
```

### POST /content
Upload new content to S3.

**Request:**
```json
{
  "fileName": "document.pdf",
  "base64Content": "base64-encoded-content"
}
```

**Response:**
```json
{
  "message": "Content uploaded successfully",
  "fileName": "document.pdf",
  "url": "s3://bucket/document.pdf"
}
```

### PUT /content/{id}
Update existing content.

**Request:**
```json
{
  "base64Content": "base64-encoded-content"
}
```

### DELETE /content/{id}
Delete content from S3.

**Response:**
```json
{
  "message": "Content deleted successfully",
  "fileName": "document.pdf"
}
```

### POST /sync
Start knowledge base synchronization job.

**Response:**
```json
{
  "message": "Knowledge base sync started",
  "ingestionJobId": "job-id",
  "status": "IN_PROGRESS"
}
```

