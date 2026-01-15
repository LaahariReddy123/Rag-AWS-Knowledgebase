class ApiClient {
    constructor() {
        this.baseUrl = this.getApiUrl();
    }

    getApiUrl() {
        const storedUrl1 = localStorage.getItem('apiGatewayUrl');
        let storedUrl = 'https://nu58s8434m.execute-api.us-east-1.amazonaws.com/prod';
        if (storedUrl) {
            return storedUrl;
        }
        
        const promptUrl = prompt('Enter your API Gateway URL (e.g., https://abc123.execute-api.us-east-1.amazonaws.com/prod):');
        if (promptUrl) {
            localStorage.setItem('apiGatewayUrl', promptUrl);
            return promptUrl;
        }
        
        return '';
    }

    setApiUrl(url) {
        this.baseUrl = url;
        localStorage.setItem('apiGatewayUrl', url);
    }

    async request(endpoint, options = {}) {
        if (!this.baseUrl) {
            throw new Error('API Gateway URL is not configured. Please set it in the settings.');
        }

        const url = `${this.baseUrl}${endpoint}`;
        const defaultOptions = {
            headers: {
                'Content-Type': 'application/json',
            },
        };

        const config = {
            ...defaultOptions,
            ...options,
            headers: {
                ...defaultOptions.headers,
                ...(options.headers || {}),
            },
        };

        try {
            const response = await fetch(url, config);
            const data = await response.json();

            if (!response.ok) {
                throw new Error(data.error || `HTTP error! status: ${response.status}`);
            }

            return data;
        } catch (error) {
            console.error('API request failed:', error);
            throw error;
        }
    }

    async queryKnowledgeBase(query) {
        return this.request('/query', {
            method: 'POST',
            body: JSON.stringify({ query }),
        });
    }

    async getContent() {
        return this.request('/content', {
            method: 'GET',
        });
    }

    async uploadContent(fileName, base64Content) {
        return this.request('/content', {
            method: 'POST',
            body: JSON.stringify({
                fileName,
                base64Content,
            }),
        });
    }

    async updateContent(contentId, base64Content) {
        return this.request(`/content/${encodeURIComponent(contentId)}`, {
            method: 'PUT',
            body: JSON.stringify({
                base64Content,
            }),
        });
    }

    async deleteContent(contentId) {
        return this.request(`/content/${encodeURIComponent(contentId)}`, {
            method: 'DELETE',
        });
    }

    async syncKnowledgeBase() {
        return this.request('/sync', {
            method: 'POST',
        });
    }
}

const apiClient = new ApiClient();

