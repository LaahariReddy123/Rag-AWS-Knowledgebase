# E-Learning Application with Amazon Bedrock Knowledge Base

A comprehensive e-learning platform that leverages Amazon Bedrock Knowledge Base for intelligent Q&A and content management. Built with Java Lambda functions, API Gateway, and a modern web frontend.

## Features

- **Intelligent Q&A**: Ask questions about course materials and get AI-powered answers using Amazon Bedrock
- **Content Management**: Upload, view, and manage course documents
- **Knowledge Base Integration**: Automatic synchronization with Bedrock Knowledge Base
- **Modern UI**: Responsive web interface with chat and content management dashboards
- **RESTful API**: Full API Gateway integration for all operations

## Architecture

- **Backend**: Java Lambda functions (Java 17)
- **Infrastructure**: AWS CloudFormation
- **Knowledge Base**: Amazon Bedrock with OpenSearch Serverless
- **Storage**: Amazon S3 for document storage
- **API**: Amazon API Gateway REST API
- **Frontend**: HTML, CSS, JavaScript (vanilla)

## Project Structure

```
AWS/elearning/
├── infrastructure/
│   └── cloudformation-template.yaml    # CloudFormation infrastructure template
├── lambda/
│   ├── query-handler/                   # Q&A query Lambda function
│   ├── content-handler/                # Content management Lambda function
│   └── common/                         # Shared Java library
├── frontend/
│   ├── index.html                      # Main HTML file
│   ├── styles.css                      # Styling
│   ├── app.js                          # Main application logic
│   ├── api-client.js                   # API Gateway client
│   ├── chat.js                         # Q&A chat interface
│   └── content-manager.js              # Content management UI
├── README.md                            # This file
├── DEPLOYMENT.md                        # Deployment instructions
└── KNOWLEDGE_BASE_SETUP.md             # Knowledge base setup guide
```

## Prerequisites

- AWS Account with appropriate permissions
- AWS CLI configured
- Java 17 JDK
- Maven 3.6+
- Node.js (optional, for local frontend testing)

## Quick Start

1. **Deploy Infrastructure**: See [DEPLOYMENT.md](DEPLOYMENT.md) for detailed steps
2. **Build Lambda Functions**: Build and deploy the Java Lambda functions
3. **Configure Frontend**: Update the API Gateway URL in the frontend
4. **Upload Content**: Add course materials to the knowledge base
5. **Start Using**: Open the frontend and start asking questions!

## Key Components

### Lambda Functions

- **Query Handler**: Processes Q&A queries against the Bedrock Knowledge Base
- **Content Handler**: Manages CRUD operations for course content and knowledge base synchronization

### API Endpoints

- `POST /query` - Submit questions to knowledge base
- `GET /content` - List all content files
- `POST /content` - Upload new content
- `PUT /content/{id}` - Update existing content
- `DELETE /content/{id}` - Delete content
- `POST /sync` - Sync knowledge base

### Frontend Features

- **Q&A Chat Interface**: Interactive chat for asking questions
- **Content Management Dashboard**: Upload and manage course materials
- **Message History**: Persistent chat history in browser storage
- **Real-time Updates**: Live content list updates

## Configuration

### Environment Variables

**Query Handler Lambda:**
- `KNOWLEDGE_BASE_ID`: Bedrock Knowledge Base ID
- `REGION`: AWS region (default: us-east-1)

**Content Handler Lambda:**
- `KNOWLEDGE_BASE_ID`: Bedrock Knowledge Base ID
- `S3_BUCKET`: S3 bucket name for content storage
- `REGION`: AWS region (default: us-east-1)

### Frontend Configuration

The frontend will prompt for the API Gateway URL on first load. This URL is stored in browser localStorage.

## Building Lambda Functions

### Common Library

```bash
cd lambda/common
mvn clean package
```

### Query Handler

```bash
cd lambda/query-handler
mvn clean package
```

### Content Handler

```bash
cd lambda/content-handler
mvn clean package
```

## Deployment

See [DEPLOYMENT.md](DEPLOYMENT.md) for comprehensive deployment instructions.

## Knowledge Base Setup

See [KNOWLEDGE_BASE_SETUP.md](KNOWLEDGE_BASE_SETUP.md) for instructions on configuring and uploading documents to the knowledge base.

## Security Considerations

- IAM roles follow least privilege principles
- S3 buckets have appropriate access policies
- API Gateway CORS is configured
- Input validation in Lambda functions

## Troubleshooting

### Lambda Function Errors

- Check CloudWatch Logs for detailed error messages
- Verify environment variables are set correctly
- Ensure IAM roles have necessary permissions

### API Gateway Issues

- Verify CORS configuration
- Check Lambda function permissions
- Ensure API Gateway deployment is complete

### Frontend Issues

- Verify API Gateway URL is correct
- Check browser console for errors
- Ensure CORS is properly configured

## Cost Considerations

- Bedrock Knowledge Base: Pay per query and storage
- OpenSearch Serverless: Pay per OCU (OpenSearch Compute Unit)
- Lambda: Pay per request and compute time
- S3: Pay for storage and requests
- API Gateway: Pay per API call

## Support

For issues or questions, refer to:
- AWS Bedrock Documentation
- AWS Lambda Documentation
- AWS API Gateway Documentation

## License

This project is provided as-is for educational and demonstration purposes.

