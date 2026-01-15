class ContentManager {
    constructor() {
        this.contentList = document.getElementById('content-list');
        this.uploadButton = document.getElementById('upload-button');
        this.syncButton = document.getElementById('sync-button');
        this.uploadModal = document.getElementById('upload-modal');
        this.uploadForm = document.getElementById('upload-form');
        
        this.initializeEventListeners();
        this.loadContent();
    }

    initializeEventListeners() {
        this.uploadButton.addEventListener('click', () => this.showUploadModal());
        this.syncButton.addEventListener('click', () => this.syncKnowledgeBase());
        
        const closeButtons = document.querySelectorAll('.close-modal');
        closeButtons.forEach(button => {
            button.addEventListener('click', () => this.hideUploadModal());
        });

        this.uploadForm.addEventListener('submit', (e) => {
            e.preventDefault();
            this.handleUpload();
        });

        this.uploadModal.addEventListener('click', (e) => {
            if (e.target === this.uploadModal) {
                this.hideUploadModal();
            }
        });
    }

    async loadContent() {
        this.contentList.innerHTML = '<div class="loading-message">Loading content...</div>';
        
        try {
            const content = await apiClient.getContent();
            this.renderContent(content);
        } catch (error) {
            console.error('Error loading content:', error);
            this.contentList.innerHTML = `<div class="loading-message" style="color: #f44336;">Error loading content: ${error.message}</div>`;
        }
    }

    renderContent(content) {
        if (!content || content.length === 0) {
            this.contentList.innerHTML = '<div class="loading-message">No content found. Upload your first document to get started.</div>';
            return;
        }

        this.contentList.innerHTML = '';
        
        content.forEach(item => {
            const contentItem = document.createElement('div');
            contentItem.className = 'content-item';
            
            const size = this.formatFileSize(item.size || 0);
            const date = item.lastModified ? new Date(item.lastModified).toLocaleDateString() : 'Unknown';
            
            contentItem.innerHTML = `
                <div class="content-item-header">
                    <div class="content-item-name">${this.escapeHtml(item.name || item.id)}</div>
                    <div class="content-item-actions">
                        <button class="action-button delete-button" data-id="${this.escapeHtml(item.id)}">Delete</button>
                    </div>
                </div>
                <div class="content-item-info">
                    <div>Size: ${size}</div>
                    <div>Modified: ${date}</div>
                </div>
            `;
            
            const deleteButton = contentItem.querySelector('.delete-button');
            deleteButton.addEventListener('click', () => this.deleteContent(item.id));
            
            this.contentList.appendChild(contentItem);
        });
    }

    showUploadModal() {
        this.uploadModal.style.display = 'block';
        document.getElementById('file-name').focus();
    }

    hideUploadModal() {
        this.uploadModal.style.display = 'none';
        this.uploadForm.reset();
    }

    async handleUpload() {
        const fileName = document.getElementById('file-name').value.trim();
        const fileContent = document.getElementById('file-content').value.trim();
        
        if (!fileName || !fileContent) {
            this.showNotification('Please fill in all fields', 'error');
            return;
        }

        try {
            let base64Content;
            
            if (this.isBase64(fileContent)) {
                base64Content = fileContent;
            } else {
                base64Content = btoa(unescape(encodeURIComponent(fileContent)));
            }

            this.uploadButton.disabled = true;
            const response = await apiClient.uploadContent(fileName, base64Content);
            
            this.showNotification('Content uploaded successfully!', 'success');
            this.hideUploadModal();
            await this.loadContent();
        } catch (error) {
            console.error('Error uploading content:', error);
            this.showNotification(`Error uploading content: ${error.message}`, 'error');
        } finally {
            this.uploadButton.disabled = false;
        }
    }

    async deleteContent(contentId) {
        if (!confirm(`Are you sure you want to delete "${contentId}"?`)) {
            return;
        }

        try {
            await apiClient.deleteContent(contentId);
            this.showNotification('Content deleted successfully!', 'success');
            await this.loadContent();
        } catch (error) {
            console.error('Error deleting content:', error);
            this.showNotification(`Error deleting content: ${error.message}`, 'error');
        }
    }

    async syncKnowledgeBase() {
        if (!confirm('This will start a knowledge base synchronization job. Continue?')) {
            return;
        }

        try {
            this.syncButton.disabled = true;
            this.syncButton.textContent = 'Syncing...';
            
            const response = await apiClient.syncKnowledgeBase();
            
            this.showNotification(
                `Knowledge base sync started! Job ID: ${response.ingestionJobId || 'N/A'}`,
                'info'
            );
        } catch (error) {
            console.error('Error syncing knowledge base:', error);
            this.showNotification(`Error syncing knowledge base: ${error.message}`, 'error');
        } finally {
            this.syncButton.disabled = false;
            this.syncButton.textContent = 'Sync Knowledge Base';
        }
    }

    formatFileSize(bytes) {
        if (bytes === 0) return '0 Bytes';
        const k = 1024;
        const sizes = ['Bytes', 'KB', 'MB', 'GB'];
        const i = Math.floor(Math.log(bytes) / Math.log(k));
        return Math.round(bytes / Math.pow(k, i) * 100) / 100 + ' ' + sizes[i];
    }

    isBase64(str) {
        try {
            return btoa(atob(str)) === str;
        } catch (err) {
            return false;
        }
    }

    escapeHtml(text) {
        const div = document.createElement('div');
        div.textContent = text;
        return div.innerHTML;
    }

    showNotification(message, type = 'info') {
        const notification = document.getElementById('notification');
        notification.textContent = message;
        notification.className = `notification ${type}`;
        notification.style.display = 'block';

        setTimeout(() => {
            notification.style.display = 'none';
        }, 5000);
    }
}

let contentManager;

