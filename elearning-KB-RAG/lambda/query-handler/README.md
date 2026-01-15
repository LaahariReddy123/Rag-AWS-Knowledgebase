# Query Handler Lambda Function

This Lambda function handles Q&A queries to the Bedrock Knowledge Base.

## Building

1. First, build the common library:
```bash
cd ../common
mvn clean package
```

2. Then build this function:
```bash
cd ../query-handler
mvn clean package
```

The JAR file will be created in the `target` directory.

## Deployment

Upload the JAR file from `target/query-handler-1.0.0.jar` to AWS Lambda, or use the CloudFormation template which will deploy it automatically.

## Environment Variables

- `KNOWLEDGE_BASE_ID`: The Bedrock Knowledge Base ID
- `REGION`: AWS region (defaults to us-east-1)

## API Request Format

```json
{
  "query": "What is machine learning?"
}
```

## API Response Format

```json
{
  "answer": "Machine learning is...",
  "query": "What is machine learning?",
  "sources": [
    {
      "content": "...",
      "s3Location": "s3://bucket/path/to/file.pdf"
    }
  ]
}
```


