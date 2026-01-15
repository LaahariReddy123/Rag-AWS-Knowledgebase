class ChatManager {
    constructor() {
        this.messages = [];
        this.chatInput = document.getElementById('chat-input');
        this.sendButton = document.getElementById('send-button');
        this.chatMessages = document.getElementById('chat-messages');
        this.loadingIndicator = document.getElementById('chat-loading');
        
        this.initializeEventListeners();
        this.loadChatHistory();
    }

    initializeEventListeners() {
        this.sendButton.addEventListener('click', () => this.sendMessage());
        this.chatInput.addEventListener('keypress', (e) => {
            if (e.key === 'Enter' && !e.shiftKey) {
                e.preventDefault();
                this.sendMessage();
            }
        });
    }

    loadChatHistory() {
        const savedMessages = localStorage.getItem('chatHistory');
        if (savedMessages) {
            try {
                this.messages = JSON.parse(savedMessages);
                this.renderMessages();
            } catch (error) {
                console.error('Error loading chat history:', error);
                this.messages = [];
            }
        }
    }

    saveChatHistory() {
        localStorage.setItem('chatHistory', JSON.stringify(this.messages));
    }

    async sendMessage() {
        const query = this.chatInput.value.trim();
        
        if (!query) {
            return;
        }

        this.addMessage('user', query);
        this.chatInput.value = '';
        this.setLoading(true);
        this.sendButton.disabled = true;

        try {
            const response = await apiClient.queryKnowledgeBase(query);
            
            this.addMessage('assistant', response.answer, query, response.sources || []);
            this.saveChatHistory();
        } catch (error) {
            console.error('Error sending message:', error);
            this.addMessage('assistant', `Error: ${error.message}. Please check your API Gateway URL configuration.`, query, []);
        } finally {
            this.setLoading(false);
            this.sendButton.disabled = false;
            this.chatInput.focus();
        }
    }

    addMessage(role, content, query = null, sources = []) {
        const message = {
            role,
            content,
            query,
            sources,
            timestamp: new Date().toISOString(),
        };

        this.messages.push(message);
        this.renderMessage(message);
        this.scrollToBottom();
    }

    renderMessages() {
        this.chatMessages.innerHTML = '';
        this.messages.forEach(message => this.renderMessage(message));
        this.scrollToBottom();
    }

    renderMessage(message) {
        const messageDiv = document.createElement('div');
        messageDiv.className = `message ${message.role}`;

        let html = '';
        
        if (message.role === 'assistant' && message.query) {
            html += `<div class="query">Q: ${this.escapeHtml(message.query)}</div>`;
        }
        
        html += `<div class="answer">${this.formatAnswer(message.content)}</div>`;
        
        if (message.sources && message.sources.length > 0) {
            html += '<div class="sources">';
            html += '<div class="sources-title">Sources:</div>';
            message.sources.forEach((source, index) => {
                html += `<div class="source-item">${index + 1}. ${this.formatSource(source)}</div>`;
            });
            html += '</div>';
        }

        messageDiv.innerHTML = html;
        this.chatMessages.appendChild(messageDiv);
    }

    formatAnswer(answer) {
        const lines = answer.split('\n');
        let formatted = '';
        
        lines.forEach(line => {
            if (line.trim().startsWith('-') || line.trim().startsWith('*')) {
                formatted += `<div style="margin-left: 20px; margin-top: 5px;">${this.escapeHtml(line)}</div>`;
            } else if (line.trim().startsWith('#')) {
                const level = (line.match(/^#+/) || [])[0].length;
                const text = line.replace(/^#+\s*/, '');
                formatted += `<h${Math.min(level, 6)} style="margin-top: 10px; margin-bottom: 5px;">${this.escapeHtml(text)}</h${Math.min(level, 6)}>`;
            } else {
                formatted += `<div style="margin-top: 5px;">${this.escapeHtml(line)}</div>`;
            }
        });
        
        return formatted || this.escapeHtml(answer);
    }

    formatSource(source) {
        if (typeof source === 'string') {
            return this.escapeHtml(source);
        }
        
        let text = '';
        if (source.content) {
            const preview = source.content.substring(0, 100);
            text += this.escapeHtml(preview);
            if (source.content.length > 100) {
                text += '...';
            }
        }
        
        if (source.s3Location) {
            text += ` <span style="opacity: 0.7;">(${this.escapeHtml(source.s3Location)})</span>`;
        }
        
        return text || 'Source reference';
    }

    escapeHtml(text) {
        const div = document.createElement('div');
        div.textContent = text;
        return div.innerHTML;
    }

    setLoading(loading) {
        this.loadingIndicator.style.display = loading ? 'block' : 'none';
    }

    scrollToBottom() {
        setTimeout(() => {
            this.chatMessages.scrollTop = this.chatMessages.scrollHeight;
        }, 100);
    }

    clearHistory() {
        this.messages = [];
        this.chatMessages.innerHTML = '';
        localStorage.removeItem('chatHistory');
    }
}

let chatManager;

