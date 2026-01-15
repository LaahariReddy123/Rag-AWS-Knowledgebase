package com.elearning;

import com.amazonaws.services.lambda.runtime.Context;
import com.amazonaws.services.lambda.runtime.RequestHandler;
import com.amazonaws.services.lambda.runtime.events.APIGatewayProxyRequestEvent;
import com.amazonaws.services.lambda.runtime.events.APIGatewayProxyResponseEvent;
import software.amazon.awssdk.auth.credentials.DefaultCredentialsProvider;
import software.amazon.awssdk.core.sync.RequestBody;
import software.amazon.awssdk.regions.Region;
import software.amazon.awssdk.services.s3.S3Client;
import software.amazon.awssdk.services.s3.model.*;
import software.amazon.awssdk.services.bedrockagent.BedrockAgentClient;
import software.amazon.awssdk.services.bedrockagent.model.*;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.JsonNode;

import java.util.*;
import java.util.stream.Collectors;

public class ContentHandler implements RequestHandler<APIGatewayProxyRequestEvent, APIGatewayProxyResponseEvent> {
    
    private final S3Client s3Client;
    private final BedrockAgentClient bedrockAgentClient;
    private final String knowledgeBaseId;
    private final String s3Bucket;
    private final String region;
    private final ObjectMapper objectMapper;
    private String dataSourceId;

    public ContentHandler() {
        this.knowledgeBaseId = System.getenv("KNOWLEDGE_BASE_ID");
        this.s3Bucket = System.getenv("S3_BUCKET");
        this.region = Optional.ofNullable(System.getenv("REGION")).filter(r -> !r.isEmpty()).orElse("us-east-1");
        this.dataSourceId = System.getenv("DATA_SOURCE_ID");
        
        if (knowledgeBaseId == null || knowledgeBaseId.isEmpty()) {
            throw new RuntimeException("KNOWLEDGE_BASE_ID environment variable is not set");
        }
        
        if (s3Bucket == null || s3Bucket.isEmpty()) {
            throw new RuntimeException("S3_BUCKET environment variable is not set");
        }
        
        if (dataSourceId == null || dataSourceId.isEmpty()) {
            throw new RuntimeException("DATA_SOURCE_ID environment variable is not set");
        }

        Region awsRegion = Region.of(this.region);
        this.s3Client = S3Client.builder()
            .region(awsRegion)
            .credentialsProvider(DefaultCredentialsProvider.create())
            .build();
        
        this.bedrockAgentClient = BedrockAgentClient.builder()
            .region(awsRegion)
            .credentialsProvider(DefaultCredentialsProvider.create())
            .build();
        
        this.objectMapper = new ObjectMapper();
    }

    @Override
    public APIGatewayProxyResponseEvent handleRequest(APIGatewayProxyRequestEvent input, Context context) {
        try {
            String httpMethod = input.getHttpMethod();
            String path = input.getPath();
            String pathParameters = input.getPathParameters() != null 
                ? input.getPathParameters().get("id") 
                : null;

            context.getLogger().log("Request: " + httpMethod + " " + path);

            switch (httpMethod) {
                case "GET":
                    return handleGetContent(input, context);
                case "POST":
                    if (path.contains("sync")) {
                        return handleSyncKnowledgeBase(input, context);
                    }
                    return handlePostContent(input, context);
                case "PUT":
                    return handlePutContent(pathParameters, input, context);
                case "DELETE":
                    return handleDeleteContent(pathParameters, context);
                default:
                    return createErrorResponse(405, "Method not allowed");
            }
        } catch (Exception e) {
            context.getLogger().log("Error processing request: " + e.getMessage());
            e.printStackTrace();
            return createErrorResponse(500, "Internal server error: " + e.getMessage());
        }
    }

    private APIGatewayProxyResponseEvent handleGetContent(APIGatewayProxyRequestEvent input, Context context) {
        try {
            ListObjectsV2Request listRequest = ListObjectsV2Request.builder()
                .bucket(s3Bucket)
                .build();

            ListObjectsV2Response listResponse = s3Client.listObjectsV2(listRequest);
            
            List<Map<String, Object>> contentList = new ArrayList<>();
            
            if (listResponse.contents() != null) {
                for (S3Object s3Object : listResponse.contents()) {
                    Map<String, Object> content = new HashMap<>();
                    content.put("id", s3Object.key());
                    content.put("name", s3Object.key());
                    content.put("size", s3Object.size());
                    content.put("lastModified", s3Object.lastModified().toString());
                    content.put("url", "s3://" + s3Bucket + "/" + s3Object.key());
                    contentList.add(content);
                }
            }

            return createSuccessResponse(contentList);
        } catch (Exception e) {
            context.getLogger().log("Error listing content: " + e.getMessage());
            return createErrorResponse(500, "Error listing content: " + e.getMessage());
        }
    }

    private APIGatewayProxyResponseEvent handlePostContent(APIGatewayProxyRequestEvent input, Context context) {
        try {
            Map<String, Object> requestBody = JsonUtils.fromJson(input.getBody(), Map.class);
            String fileName = (String) requestBody.get("fileName");
            String content = (String) requestBody.get("content");
            String base64Content = (String) requestBody.get("base64Content");

            if (fileName == null || fileName.trim().isEmpty()) {
                return createErrorResponse(400, "fileName is required");
            }

            byte[] fileBytes;
            if (base64Content != null && !base64Content.isEmpty()) {
                fileBytes = Base64.getDecoder().decode(base64Content);
            } else if (content != null) {
                fileBytes = content.getBytes();
            } else {
                return createErrorResponse(400, "Either content or base64Content is required");
            }

            PutObjectRequest putRequest = PutObjectRequest.builder()
                .bucket(s3Bucket)
                .key(fileName)
                .contentType("application/octet-stream")
                .build();

            s3Client.putObject(putRequest, RequestBody.fromBytes(fileBytes));

            Map<String, Object> response = new HashMap<>();
            response.put("message", "Content uploaded successfully");
            response.put("fileName", fileName);
            response.put("url", "s3://" + s3Bucket + "/" + fileName);

            return createSuccessResponse(response);
        } catch (Exception e) {
            context.getLogger().log("Error uploading content: " + e.getMessage());
            return createErrorResponse(500, "Error uploading content: " + e.getMessage());
        }
    }

    private APIGatewayProxyResponseEvent handlePutContent(String contentId, APIGatewayProxyRequestEvent input, Context context) {
        try {
            if (contentId == null || contentId.trim().isEmpty()) {
                return createErrorResponse(400, "Content ID is required");
            }

            Map<String, Object> requestBody = JsonUtils.fromJson(input.getBody(), Map.class);
            String content = (String) requestBody.get("content");
            String base64Content = (String) requestBody.get("base64Content");

            byte[] fileBytes;
            if (base64Content != null && !base64Content.isEmpty()) {
                fileBytes = Base64.getDecoder().decode(base64Content);
            } else if (content != null) {
                fileBytes = content.getBytes();
            } else {
                return createErrorResponse(400, "Either content or base64Content is required");
            }

            PutObjectRequest putRequest = PutObjectRequest.builder()
                .bucket(s3Bucket)
                .key(contentId)
                .contentType("application/octet-stream")
                .build();

            s3Client.putObject(putRequest, RequestBody.fromBytes(fileBytes));

            Map<String, Object> response = new HashMap<>();
            response.put("message", "Content updated successfully");
            response.put("fileName", contentId);
            response.put("url", "s3://" + s3Bucket + "/" + contentId);

            return createSuccessResponse(response);
        } catch (Exception e) {
            context.getLogger().log("Error updating content: " + e.getMessage());
            return createErrorResponse(500, "Error updating content: " + e.getMessage());
        }
    }

    private APIGatewayProxyResponseEvent handleDeleteContent(String contentId, Context context) {
        try {
            if (contentId == null || contentId.trim().isEmpty()) {
                return createErrorResponse(400, "Content ID is required");
            }

            DeleteObjectRequest deleteRequest = DeleteObjectRequest.builder()
                .bucket(s3Bucket)
                .key(contentId)
                .build();

            s3Client.deleteObject(deleteRequest);

            Map<String, Object> response = new HashMap<>();
            response.put("message", "Content deleted successfully");
            response.put("fileName", contentId);

            return createSuccessResponse(response);
        } catch (Exception e) {
            context.getLogger().log("Error deleting content: " + e.getMessage());
            return createErrorResponse(500, "Error deleting content: " + e.getMessage());
        }
    }

    private APIGatewayProxyResponseEvent handleSyncKnowledgeBase(APIGatewayProxyRequestEvent input, Context context) {
        try {
            StartIngestionJobRequest startRequest = StartIngestionJobRequest.builder()
                .knowledgeBaseId(knowledgeBaseId)
                .dataSourceId(getDataSourceId())
                .build();

            StartIngestionJobResponse startResponse = bedrockAgentClient.startIngestionJob(startRequest);

            Map<String, Object> response = new HashMap<>();
            response.put("message", "Knowledge base sync started");
            response.put("ingestionJobId", startResponse.ingestionJob().ingestionJobId());
            response.put("status", startResponse.ingestionJob().status().toString());

            return createSuccessResponse(response);
        } catch (Exception e) {
            context.getLogger().log("Error syncing knowledge base: " + e.getMessage());
            return createErrorResponse(500, "Error syncing knowledge base: " + e.getMessage());
        }
    }

    private String getDataSourceId() {
        return dataSourceId;
    }

    private APIGatewayProxyResponseEvent createSuccessResponse(Object data) {
        APIGatewayProxyResponseEvent response = new APIGatewayProxyResponseEvent();
        response.setStatusCode(200);
        response.setBody(JsonUtils.toJson(data));
        
        Map<String, String> headers = new HashMap<>();
        headers.put("Content-Type", "application/json");
        headers.put("Access-Control-Allow-Origin", "*");
        headers.put("Access-Control-Allow-Methods", "GET,POST,PUT,DELETE,OPTIONS");
        headers.put("Access-Control-Allow-Headers", "Content-Type,X-Amz-Date,Authorization,X-Api-Key");
        response.setHeaders(headers);
        
        return response;
    }

    private APIGatewayProxyResponseEvent createErrorResponse(int statusCode, String message) {
        APIGatewayProxyResponseEvent response = new APIGatewayProxyResponseEvent();
        response.setStatusCode(statusCode);
        
        Map<String, String> errorBody = new HashMap<>();
        errorBody.put("error", message);
        response.setBody(JsonUtils.toJson(errorBody));
        
        Map<String, String> headers = new HashMap<>();
        headers.put("Content-Type", "application/json");
        headers.put("Access-Control-Allow-Origin", "*");
        headers.put("Access-Control-Allow-Methods", "GET,POST,PUT,DELETE,OPTIONS");
        headers.put("Access-Control-Allow-Headers", "Content-Type,X-Amz-Date,Authorization,X-Api-Key");
        response.setHeaders(headers);
        
        return response;
    }
}

