
$(document).ready(function () {

    
    $('.tab-btn').on('click', function () {
        const tab = $(this).data('tab');

        $('.tab-btn').removeClass('active');
        $(this).addClass('active');

        if (tab === 'signin') {
            $('#signin-form').fadeIn(300);
            $('#signup-form').fadeOut(300);
        } else {
            $('#signin-form').fadeOut(300);
            $('#signup-form').fadeIn(300);
        }
    });

    
    $('#signin-form').on('submit', function (e) {
        e.preventDefault();

        const email = $('#signin-email').val().trim();
        const password = $('#signin-password').val();

        if (!email || !password) {
            showAlert('Please fill in all fields', 'error');
            return;
        }

        const $btn = $(this).find('button[type="submit"]');
        const originalText = $btn.text();
        $btn.text('Signing in...').prop('disabled', true);

        apiCall(API.AUTH.LOGIN, 'POST', { Email: email, Password: password })
            .done(function (response) {
                if (response.Success) {
                    
                    showAlert('Login successful! Redirecting...', 'success');

                    
                    setTimeout(() => {
                        window.location.replace('Dashboard.html');
                    }, 500);
                } else {
                    showAlert(response.Message || 'Invalid credentials', 'error');
                    $btn.text(originalText).prop('disabled', false);
                }
            })
            .fail(function () {
                showAlert('Connection error. Please try again.', 'error');
                $btn.text(originalText).prop('disabled', false);
            });
    });


    
    $('#signup-form').on('submit', function (e) {
        e.preventDefault();

        const name = $('#signup-name').val().trim();
        const email = $('#signup-email').val().trim();
        const password = $('#signup-password').val();

        if (!name || !email || !password) {
            showAlert('Please fill in all fields', 'error');
            return;
        }

        if (password.length < 6) {
            showAlert('Password must be at least 6 characters', 'error');
            return;
        }

        const $btn = $(this).find('button[type="submit"]');
        const originalText = $btn.text();
        $btn.text('Creating account...').prop('disabled', true);

        
        apiCall(API.AUTH.SIGNUP, 'POST', {
            Name: name,
            Email: email,
            Password: password
        })
            .done(function (response) {
                if (response.Success) {
                    showAlert('Account created! Redirecting...', 'success');
                    setTimeout(() => {
                        window.location.href = 'Dashboard.html';
                    }, 1000);
                } else {
                    showAlert(response.Message || 'Failed to create account', 'error');
                    $btn.text(originalText).prop('disabled', false);
                }
            })
            .fail(function (xhr, status, error) {
                showAlert('Connection error. Please try again.', 'error');
                $btn.text(originalText).prop('disabled', false);
            });
    });

    
    function showAlert(message, type) {
        const alertClass = type === 'error' ? 'alert-error' : 'alert-success';
        const $alert = $(`<div class="alert ${alertClass}">${message}</div>`).hide();

        $('#alert-container').empty().append($alert);
        $alert.fadeIn(300);

        setTimeout(() => {
            $alert.fadeOut(300, function () {
                $(this).remove();
            });
        }, 5000);
    }
});