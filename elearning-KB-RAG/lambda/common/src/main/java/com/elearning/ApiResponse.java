package com.elearning;

import java.util.HashMap;
import java.util.Map;

public class ApiResponse {
    private int statusCode;
    private Map<String, String> headers;
    private String body;

    public ApiResponse() {
        this.headers = new HashMap<>();
        this.headers.put("Content-Type", "application/json");
        this.headers.put("Access-Control-Allow-Origin", "*");
        this.headers.put("Access-Control-Allow-Methods", "GET,POST,PUT,DELETE,OPTIONS");
        this.headers.put("Access-Control-Allow-Headers", "Content-Type,X-Amz-Date,Authorization,X-Api-Key");
    }

    public static ApiResponse success(Object data) {
        ApiResponse response = new ApiResponse();
        response.setStatusCode(200);
        response.setBody(JsonUtils.toJson(data));
        return response;
    }

    public static ApiResponse error(int statusCode, String message) {
        ApiResponse response = new ApiResponse();
        response.setStatusCode(statusCode);
        Map<String, String> errorBody = new HashMap<>();
        errorBody.put("error", message);
        response.setBody(JsonUtils.toJson(errorBody));
        return response;
    }

    public int getStatusCode() {
        return statusCode;
    }

    public void setStatusCode(int statusCode) {
        this.statusCode = statusCode;
    }

    public Map<String, String> getHeaders() {
        return headers;
    }

    public void setHeaders(Map<String, String> headers) {
        this.headers = headers;
    }

    public String getBody() {
        return body;
    }

    public void setBody(String body) {
        this.body = body;
    }
}


