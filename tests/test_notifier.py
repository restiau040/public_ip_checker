import unittest
from unittest.mock import Mock, patch, MagicMock
import os
import sys
import requests

# Add src directory to path
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'src'))

from src.notifier import Notifier


class TestNotifier(unittest.TestCase):

    def setUp(self):
        """Set up test fixtures before each test method."""
        self.notifier = Notifier()
        self.test_message = "Test notification message"
        self.test_token = "test_pushover_token_123"
        self.test_user_key = "test_user_key_456"

    def test_send_pushover_notification_success(self):
        """Test successful Pushover notification sending."""
        with patch.dict(os.environ, {
            "PUSHOVER_TOKEN": self.test_token,
            "PUSHOVER_USER_KEY": self.test_user_key
        }):
            with patch('notifier.requests.post') as mock_post:
                # Mock successful response
                mock_response = Mock()
                mock_response.raise_for_status.return_value = None
                mock_post.return_value = mock_response
                
                self.notifier.send_pushover_notification(self.test_message)
                
                # Verify requests.post was called with correct parameters
                mock_post.assert_called_once()
                call_args = mock_post.call_args
                
                # Check URL
                expected_url = "https://api.pushover.net/1/messages.json"
                self.assertEqual(call_args[0][0], expected_url)
                
                # Check payload
                expected_payload = {
                    "token": self.test_token,
                    "user": self.test_user_key,
                    "message": self.test_message
                }
                self.assertEqual(call_args[1]['data'], expected_payload)
                
                # Verify raise_for_status was called
                mock_response.raise_for_status.assert_called_once()

    def test_send_pushover_notification_missing_token(self):
        """Test notification handling when PUSHOVER_TOKEN is missing."""
        with patch.dict(os.environ, {
            "PUSHOVER_USER_KEY": self.test_user_key
        }, clear=True):
            with patch('notifier.requests.post') as mock_post:
                with patch('notifier.logging.error') as mock_log_error:
                    
                    self.notifier.send_pushover_notification(self.test_message)
                    
                    # Should not make HTTP request
                    mock_post.assert_not_called()
                    
                    # Should log error
                    mock_log_error.assert_called_once_with("Pushover credentials are not set.")

    def test_send_pushover_notification_missing_user_key(self):
        """Test notification handling when PUSHOVER_USER_KEY is missing."""
        with patch.dict(os.environ, {
            "PUSHOVER_TOKEN": self.test_token
        }, clear=True):
            with patch('notifier.requests.post') as mock_post:
                with patch('notifier.logging.error') as mock_log_error:
                    
                    self.notifier.send_pushover_notification(self.test_message)
                    
                    # Should not make HTTP request
                    mock_post.assert_not_called()
                    
                    # Should log error
                    mock_log_error.assert_called_once_with("Pushover credentials are not set.")

    def test_send_pushover_notification_missing_both_credentials(self):
        """Test notification handling when both credentials are missing."""
        with patch.dict(os.environ, {}, clear=True):
            with patch('notifier.requests.post') as mock_post:
                with patch('notifier.logging.error') as mock_log_error:
                    
                    self.notifier.send_pushover_notification(self.test_message)
                    
                    # Should not make HTTP request
                    mock_post.assert_not_called()
                    
                    # Should log error
                    mock_log_error.assert_called_once_with("Pushover credentials are not set.")

    def test_send_pushover_notification_empty_credentials(self):
        """Test notification handling when credentials are empty strings."""
        with patch.dict(os.environ, {
            "PUSHOVER_TOKEN": "",
            "PUSHOVER_USER_KEY": ""
        }):
            with patch('notifier.requests.post') as mock_post:
                with patch('notifier.logging.error') as mock_log_error:
                    
                    self.notifier.send_pushover_notification(self.test_message)
                    
                    # Should not make HTTP request
                    mock_post.assert_not_called()
                    
                    # Should log error
                    mock_log_error.assert_called_once_with("Pushover credentials are not set.")

    def test_send_pushover_notification_request_exception(self):
        """Test notification handling when requests.post raises an exception."""
        with patch.dict(os.environ, {
            "PUSHOVER_TOKEN": self.test_token,
            "PUSHOVER_USER_KEY": self.test_user_key
        }):
            with patch('notifier.requests.post') as mock_post:
                with patch('notifier.logging.error') as mock_log_error:
                    # Mock requests exception
                    test_exception = requests.RequestException("Network error")
                    mock_post.side_effect = test_exception
                    
                    self.notifier.send_pushover_notification(self.test_message)
                    
                    # Should attempt HTTP request
                    mock_post.assert_called_once()
                    
                    # Should log error with exception details
                    mock_log_error.assert_called_once_with(
                        f"Failed to send Pushover notification: {test_exception}"
                    )

    def test_send_pushover_notification_http_error(self):
        """Test notification handling when HTTP response indicates an error."""
        with patch.dict(os.environ, {
            "PUSHOVER_TOKEN": self.test_token,
            "PUSHOVER_USER_KEY": self.test_user_key
        }):
            with patch('notifier.requests.post') as mock_post:
                with patch('notifier.logging.error') as mock_log_error:
                    # Mock HTTP error response
                    mock_response = Mock()
                    http_error = requests.HTTPError("400 Bad Request")
                    mock_response.raise_for_status.side_effect = http_error
                    mock_post.return_value = mock_response
                    
                    self.notifier.send_pushover_notification(self.test_message)
                    
                    # Should attempt HTTP request
                    mock_post.assert_called_once()
                    
                    # Should call raise_for_status
                    mock_response.raise_for_status.assert_called_once()
                    
                    # Should log error
                    mock_log_error.assert_called_once_with(
                        f"Failed to send Pushover notification: {http_error}"
                    )

    def test_send_pushover_notification_successful_logging(self):
        """Test that successful notifications are logged."""
        with patch.dict(os.environ, {
            "PUSHOVER_TOKEN": self.test_token,
            "PUSHOVER_USER_KEY": self.test_user_key
        }):
            with patch('notifier.requests.post') as mock_post:
                with patch('notifier.logging.info') as mock_log_info:
                    # Mock successful response
                    mock_response = Mock()
                    mock_response.raise_for_status.return_value = None
                    mock_post.return_value = mock_response
                    
                    self.notifier.send_pushover_notification(self.test_message)
                    
                    # Should log success
                    mock_log_info.assert_called_once_with("Pushover notification sent successfully.")

    def test_send_pushover_notification_with_special_characters(self):
        """Test notification with special characters in message."""
        special_message = "Test message with émojis 🚀 and symbols: @#$%^&*()"
        
        with patch.dict(os.environ, {
            "PUSHOVER_TOKEN": self.test_token,
            "PUSHOVER_USER_KEY": self.test_user_key
        }):
            with patch('notifier.requests.post') as mock_post:
                mock_response = Mock()
                mock_response.raise_for_status.return_value = None
                mock_post.return_value = mock_response
                
                self.notifier.send_pushover_notification(special_message)
                
                # Verify the special message was included in payload
                call_args = mock_post.call_args
                payload = call_args[1]['data']
                self.assertEqual(payload['message'], special_message)

    def test_send_pushover_notification_with_long_message(self):
        """Test notification with a very long message."""
        long_message = "A" * 1000  # 1000 character message
        
        with patch.dict(os.environ, {
            "PUSHOVER_TOKEN": self.test_token,
            "PUSHOVER_USER_KEY": self.test_user_key
        }):
            with patch('notifier.requests.post') as mock_post:
                mock_response = Mock()
                mock_response.raise_for_status.return_value = None
                mock_post.return_value = mock_response
                
                self.notifier.send_pushover_notification(long_message)
                
                # Verify the long message was included in payload
                call_args = mock_post.call_args
                payload = call_args[1]['data']
                self.assertEqual(payload['message'], long_message)

    def test_send_pushover_notification_payload_structure(self):
        """Test that the payload has exactly the expected structure."""
        with patch.dict(os.environ, {
            "PUSHOVER_TOKEN": self.test_token,
            "PUSHOVER_USER_KEY": self.test_user_key
        }):
            with patch('notifier.requests.post') as mock_post:
                mock_response = Mock()
                mock_response.raise_for_status.return_value = None
                mock_post.return_value = mock_response
                
                self.notifier.send_pushover_notification(self.test_message)
                
                # Get the actual payload sent
                call_args = mock_post.call_args
                actual_payload = call_args[1]['data']
                
                # Verify payload has exactly these keys and values
                expected_keys = {"token", "user", "message"}
                self.assertEqual(set(actual_payload.keys()), expected_keys)
                self.assertEqual(actual_payload["token"], self.test_token)
                self.assertEqual(actual_payload["user"], self.test_user_key)
                self.assertEqual(actual_payload["message"], self.test_message)


if __name__ == '__main__':
    unittest.main()
