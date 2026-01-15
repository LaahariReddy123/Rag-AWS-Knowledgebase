package com.elearning;

import software.amazon.awssdk.auth.credentials.DefaultCredentialsProvider;
import software.amazon.awssdk.core.SdkBytes;
import software.amazon.awssdk.regions.Region;
import software.amazon.awssdk.services.bedrockruntime.BedrockRuntimeClient;
import software.amazon.awssdk.services.bedrockruntime.model.InvokeModelRequest;
import software.amazon.awssdk.services.bedrockruntime.model.InvokeModelResponse;
import software.amazon.awssdk.services.bedrockagentruntime.BedrockAgentRuntimeClient;
import software.amazon.awssdk.services.bedrockagentruntime.model.Citation;
import software.amazon.awssdk.services.bedrockagentruntime.model.KnowledgeBaseRetrieveAndGenerateConfiguration;
import software.amazon.awssdk.services.bedrockagentruntime.model.KnowledgeBaseRetrievalConfiguration;
import software.amazon.awssdk.services.bedrockagentruntime.model.KnowledgeBaseVectorSearchConfiguration;
import software.amazon.awssdk.services.bedrockagentruntime.model.RetrieveAndGenerateConfiguration;
import software.amazon.awssdk.services.bedrockagentruntime.model.RetrieveAndGenerateInput;
import software.amazon.awssdk.services.bedrockagentruntime.model.RetrieveAndGenerateRequest;
import software.amazon.awssdk.services.bedrockagentruntime.model.RetrieveAndGenerateResponse;
import software.amazon.awssdk.services.bedrockagentruntime.model.RetrieveAndGenerateType;
import software.amazon.awssdk.services.bedrockagentruntime.model.RetrievalResultContent;
import software.amazon.awssdk.services.bedrockagentruntime.model.RetrievalResultLocation;
import software.amazon.awssdk.services.bedrockagentruntime.model.RetrievedReference;
import software.amazon.awssdk.services.bedrockagentruntime.model.SearchType;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.JsonNode;

import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;

public class BedrockClient {
    private final BedrockAgentRuntimeClient bedrockAgentClient;
    private final BedrockRuntimeClient bedrockRuntimeClient;
    private final String knowledgeBaseId;
    private final String region;
    private final String modelId;
    private final String modelArn;
    private final ObjectMapper objectMapper;

    public BedrockClient(String knowledgeBaseId, String region) {
        this.knowledgeBaseId = knowledgeBaseId;
        this.region = region;
        this.objectMapper = new ObjectMapper();
        this.modelId = Optional.ofNullable(System.getenv("MODEL_ID"))
            .filter(id -> !id.isEmpty())
            .orElse("anthropic.claude-3-haiku-20240307-v1:0");
        this.modelArn = String.format("arn:aws:bedrock:%s::foundation-model/%s", region, modelId);
        
        Region awsRegion = Region.of(region);
        this.bedrockAgentClient = BedrockAgentRuntimeClient.builder()
            .region(awsRegion)
            .credentialsProvider(DefaultCredentialsProvider.create())
            .build();
        
        this.bedrockRuntimeClient = BedrockRuntimeClient.builder()
            .region(awsRegion)
            .credentialsProvider(DefaultCredentialsProvider.create())
            .build();
    }

    public QueryResponse queryKnowledgeBase(String query) {
        try {
            KnowledgeBaseRetrievalConfiguration retrievalConfiguration = KnowledgeBaseRetrievalConfiguration.builder()
                .vectorSearchConfiguration(KnowledgeBaseVectorSearchConfiguration.builder()
                    .numberOfResults(5)
                    .overrideSearchType(SearchType.HYBRID)
                    .build())
                .build();

            KnowledgeBaseRetrieveAndGenerateConfiguration kbConfig = KnowledgeBaseRetrieveAndGenerateConfiguration.builder()
                .knowledgeBaseId(knowledgeBaseId)
                .modelArn(modelArn)
                .retrievalConfiguration(retrievalConfiguration)
                .build();

            RetrieveAndGenerateConfiguration ragConfiguration = RetrieveAndGenerateConfiguration.builder()
                .type(RetrieveAndGenerateType.KNOWLEDGE_BASE)
                .knowledgeBaseConfiguration(kbConfig)
                .build();

            RetrieveAndGenerateRequest request = RetrieveAndGenerateRequest.builder()
                .input(RetrieveAndGenerateInput.builder()
                    .text(query)
                    .build())
                .retrieveAndGenerateConfiguration(ragConfiguration)
                .build();

            RetrieveAndGenerateResponse response = bedrockAgentClient.retrieveAndGenerate(request);

            String answer = response.output().text();
            List<Citation> citations = response.hasCitations() 
                ? response.citations()
                : Collections.emptyList();

            List<Source> sources = new ArrayList<>();
            for (Citation citation : citations) {
                List<RetrievedReference> references = citation.hasRetrievedReferences()
                    ? citation.retrievedReferences()
                    : Collections.emptyList();

                for (RetrievedReference reference : references) {
                    Source source = new Source();
                    RetrievalResultContent content = reference.content();
                    if (content != null) {
                        source.setContent(content.text());
                    }

                    RetrievalResultLocation location = reference.location();
                    if (location != null && location.s3Location() != null) {
                        source.setS3Location(location.s3Location().uri());
                    }

                    sources.add(source);
                }
            }

            QueryResponse queryResponse = new QueryResponse();
            queryResponse.setAnswer(answer);
            queryResponse.setSources(sources);
            queryResponse.setQuery(query);

            return queryResponse;
        } catch (Exception e) {
            throw new RuntimeException("Error querying knowledge base: " + e.getMessage(), e);
        }
    }

    public String generateResponse(String prompt, String context) {
        try {
            Map<String, Object> requestBody = new HashMap<>();
            requestBody.put("anthropic_version", "bedrock-2023-05-31");
            
            List<Map<String, String>> messages = new ArrayList<>();
            Map<String, String> message = new HashMap<>();
            message.put("role", "user");
            message.put("content", context + "\n\nQuestion: " + prompt);
            messages.add(message);
            requestBody.put("messages", messages);
            
            requestBody.put("max_tokens", 2048);
            requestBody.put("temperature", 0.7);

            String requestBodyJson = objectMapper.writeValueAsString(requestBody);

            InvokeModelRequest request = InvokeModelRequest.builder()
                .modelId(modelId)
                .body(SdkBytes.fromUtf8String(requestBodyJson))
                .build();

            InvokeModelResponse response = bedrockRuntimeClient.invokeModel(request);
            String responseBody = response.body().asUtf8String();
            
            JsonNode jsonNode = objectMapper.readTree(responseBody);
            return jsonNode.get("content").get(0).get("text").asText();
        } catch (Exception e) {
            throw new RuntimeException("Error generating response: " + e.getMessage(), e);
        }
    }

    public static class QueryResponse {
        private String answer;
        private List<Source> sources;
        private String query;

        public String getAnswer() {
            return answer;
        }

        public void setAnswer(String answer) {
            this.answer = answer;
        }

        public List<Source> getSources() {
            return sources;
        }

        public void setSources(List<Source> sources) {
            this.sources = sources;
        }

        public String getQuery() {
            return query;
        }

        public void setQuery(String query) {
            this.query = query;
        }
    }

    public static class Source {
        private String content;
        private String s3Location;

        public String getContent() {
            return content;
        }

        public void setContent(String content) {
            this.content = content;
        }

        public String getS3Location() {
            return s3Location;
        }

        public void setS3Location(String s3Location) {
            this.s3Location = s3Location;
        }
    }
}


