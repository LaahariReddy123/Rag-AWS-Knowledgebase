package com.elearning;

import com.amazonaws.services.lambda.runtime.Context;
import com.amazonaws.services.lambda.runtime.RequestHandler;
import com.amazonaws.services.lambda.runtime.events.APIGatewayProxyRequestEvent;
import com.amazonaws.services.lambda.runtime.events.APIGatewayProxyResponseEvent;
import com.elearning.BedrockClient.QueryResponse;

import java.util.Map;

public class QueryHandler implements RequestHandler<APIGatewayProxyRequestEvent, APIGatewayProxyResponseEvent> {
    
    private BedrockClient bedrockClient;
    private String knowledgeBaseId;
    private String region;

    public QueryHandler() {
        this.knowledgeBaseId = System.getenv("KNOWLEDGE_BASE_ID");
        this.region = System.getenv("REGION");
        
        if (knowledgeBaseId == null || knowledgeBaseId.isEmpty()) {
            throw new RuntimeException("KNOWLEDGE_BASE_ID environment variable is not set");
        }
        
        if (region == null || region.isEmpty()) {
            region = "us-east-1";
        }
        
        this.bedrockClient = new BedrockClient(knowledgeBaseId, region);
    }

    @Override
    public APIGatewayProxyResponseEvent handleRequest(APIGatewayProxyRequestEvent input, Context context) {
        try {
            context.getLogger().log("Received query request: " + input.getBody());
            
            Map<String, Object> requestBody = JsonUtils.fromJson(input.getBody(), Map.class);
            String query = (String) requestBody.get("query");
            
            if (query == null || query.trim().isEmpty()) {
                return createErrorResponse(400, "Query parameter is required");
            }

            QueryResponse response = bedrockClient.queryKnowledgeBase(query);
            
            Map<String, Object> responseBody = new java.util.HashMap<>();
            responseBody.put("answer", response.getAnswer());
            responseBody.put("query", response.getQuery());
            responseBody.put("sources", response.getSources());
            
            return createSuccessResponse(responseBody);
            
        } catch (Exception e) {
            context.getLogger().log("Error processing query: " + e.getMessage());
            e.printStackTrace();
            return createErrorResponse(500, "Internal server error: " + e.getMessage());
        }
    }

    private APIGatewayProxyResponseEvent createSuccessResponse(Object data) {
        APIGatewayProxyResponseEvent response = new APIGatewayProxyResponseEvent();
        response.setStatusCode(200);
        response.setBody(JsonUtils.toJson(data));
        
        Map<String, String> headers = new java.util.HashMap<>();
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
        
        Map<String, String> errorBody = new java.util.HashMap<>();
        errorBody.put("error", message);
        response.setBody(JsonUtils.toJson(errorBody));
        
        Map<String, String> headers = new java.util.HashMap<>();
        headers.put("Content-Type", "application/json");
        headers.put("Access-Control-Allow-Origin", "*");
        headers.put("Access-Control-Allow-Methods", "GET,POST,PUT,DELETE,OPTIONS");
        headers.put("Access-Control-Allow-Headers", "Content-Type,X-Amz-Date,Authorization,X-Api-Key");
        response.setHeaders(headers);
        
        return response;
    }
}
