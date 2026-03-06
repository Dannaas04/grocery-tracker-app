
$(document).ready(function () {
    let chatHistory = [];

    
    $('#chat-toggle-btn').on('click', function () {
        $('#chatbot-container').toggleClass('open');
        if ($('#chatbot-container').hasClass('open')) {
            $('#chat-input').focus();
            
            if (chatHistory.length === 0) {
                addBotMessage("Hi! I'm your recipe assistant. I can suggest recipes based on your available groceries. What would you like to cook today?");
            }
        }
    });

   
    $('#chat-close-btn').on('click', function () {
        $('#chatbot-container').removeClass('open');
    });

    
    $('#chat-form').on('submit', function (e) {
        e.preventDefault();
        sendMessage();
    });

  
    $('#chat-send-btn').on('click', function () {
        sendMessage();
    });

    
    $('.chat-quick-action').on('click', function () {
        const action = $(this).data('action');
        let message = '';

        switch (action) {
            case 'suggest':
                message = 'Can you suggest a recipe based on my expiring groceries?';
                break;
            case 'quick':
                message = 'What can I make quickly (under 30 minutes)?';
                break;
            case 'healthy':
                message = 'Suggest a healthy recipe with my available ingredients';
                break;
        }

        $('#chat-input').val(message);
        sendMessage();
    });

    function sendMessage() {
        const message = $('#chat-input').val().trim();

        if (!message) return;

        
        addUserMessage(message);
        $('#chat-input').val('');

        
        showTypingIndicator();

        console.log('Sending message:', message);

        
        $.ajax({
            url: '/ChatbotHandler.ashx?action=chat',
            method: 'POST',
            contentType: 'application/json',
            data: JSON.stringify({ message: message }),
            timeout: 30000,
            dataType: 'text', 

            success: function (responseText, status, xhr) {
                console.log('Raw response:', responseText);
                hideTypingIndicator();

                try {
                    
                    const res = JSON.parse(responseText);
                    console.log('Parsed response:', res);

                  
                    if (res && res.Success) {
                        if (res.Data && res.Data.response) {
                            addBotMessage(res.Data.response);
                        } else {
                            addBotMessage('Sorry, I received an empty response.');
                        }
                    } else {
                        
                        const errorMsg = res.Message || 'Unknown error occurred';
                        addBotMessage('Error: ' + errorMsg);
                    }
                } catch (parseError) {
                    console.error('JSON parse error:', parseError);
                    console.error('Response text:', responseText);
                    addBotMessage('Error: Could not parse server response. Response was: ' + responseText.substring(0, 100));
                }
            },

            error: function (xhr, status, error) {
                console.error('AJAX Error:', status, error);
                console.error('Status Code:', xhr.status);
                console.error('Response Text:', xhr.responseText);
                hideTypingIndicator();

                let errorMessage = 'Sorry, there was an error processing your request.';

                if (status === 'timeout') {
                    errorMessage = 'Request timed out. Please try again.';
                } else if (status === 'parsererror') {
                    errorMessage = 'Error parsing server response. Please try again.';
                } else if (xhr.status === 500) {
                    errorMessage = 'Server error. Please try again later.';
                } else if (xhr.status === 0) {
                    errorMessage = 'Network error. Please check your connection.';
                } else if (xhr.responseText) {
                    try {
                        const errorResponse = JSON.parse(xhr.responseText);
                        if (errorResponse.Message) {
                            errorMessage = 'Error: ' + errorResponse.Message;
                        } else if (errorResponse.Success === false) {
                            errorMessage = 'Error: ' + (errorResponse.Message || 'Unknown error');
                        }
                    } catch (e) {
                        
                        console.error('Could not parse error response:', e);
                        if (xhr.responseText.length > 0 && xhr.responseText.length < 500) {
                            errorMessage = 'Server error: ' + xhr.responseText.substring(0, 200);
                        }
                    }
                }

                addBotMessage(errorMessage);
            },

            complete: function () {
                
                hideTypingIndicator();
            }
        });
    }

    function addUserMessage(message) {
        const messageHtml = `
            <div class="chat-message user-message">
                <div class="message-content">${escapeHtml(message)}</div>
            </div>
        `;

        $('#chat-messages').append(messageHtml);
        scrollToBottom();
    }

    function addBotMessage(message) {
        const messageHtml = `
            <div class="chat-message bot-message">
                <div class="message-avatar">??</div>
                <div class="message-content">${formatBotMessage(message)}</div>
            </div>
        `;

        $('#chat-messages').append(messageHtml);
        scrollToBottom();
    }

    function showTypingIndicator() {
        
        hideTypingIndicator();

        const typingHtml = `
            <div class="chat-message bot-message typing-indicator" id="typing-indicator">
                <div class="message-avatar">??</div>
                <div class="message-content">
                    <div class="typing-dots">
                        <span></span><span></span><span></span>
                    </div>
                </div>
            </div>
        `;

        $('#chat-messages').append(typingHtml);
        scrollToBottom();
    }

    function hideTypingIndicator() {
        $('#typing-indicator').remove();
    }

    function scrollToBottom() {
        const chatMessages = document.getElementById('chat-messages');
        if (chatMessages) {
            chatMessages.scrollTop = chatMessages.scrollHeight;
        }
    }

    function formatBotMessage(message) {
        
        message = escapeHtml(message);

        
        message = message.replace(/\*\*(.*?)\*\*/g, '<strong>$1</strong>');

        
        message = message.replace(/\*(.*?)\*/g, '<em>$1</em>');

        
        const lines = message.split('\n');
        let inList = false;
        let formattedLines = [];

        for (let line of lines) {
            const trimmed = line.trim();
            if (trimmed.startsWith('-')) {
                if (!inList) {
                    formattedLines.push('<ul>');
                    inList = true;
                }
                formattedLines.push('<li>' + trimmed.substring(1).trim() + '</li>');
            } else {
                if (inList) {
                    formattedLines.push('</ul>');
                    inList = false;
                }
                if (trimmed.length > 0) {
                    formattedLines.push(trimmed + '<br>');
                }
            }
        }

        if (inList) {
            formattedLines.push('</ul>');
        }

        return formattedLines.join('');
    }

    function escapeHtml(text) {
        const div = document.createElement('div');
        div.textContent = text;
        return div.innerHTML;
    }
});