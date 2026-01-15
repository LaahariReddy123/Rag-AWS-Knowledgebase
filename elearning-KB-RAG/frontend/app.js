document.addEventListener('DOMContentLoaded', () => {
    initializeTabs();
    initializeManagers();
});

function initializeTabs() {
    const tabButtons = document.querySelectorAll('.tab-button');
    const tabContents = document.querySelectorAll('.tab-content');

    tabButtons.forEach(button => {
        button.addEventListener('click', () => {
            const targetTab = button.getAttribute('data-tab');

            tabButtons.forEach(btn => btn.classList.remove('active'));
            tabContents.forEach(content => content.classList.remove('active'));

            button.classList.add('active');
            document.getElementById(`${targetTab}-tab`).classList.add('active');
        });
    });
}

function initializeManagers() {
    chatManager = new ChatManager();
    contentManager = new ContentManager();
}

window.addEventListener('beforeunload', () => {
    if (chatManager) {
        chatManager.saveChatHistory();
    }
});

