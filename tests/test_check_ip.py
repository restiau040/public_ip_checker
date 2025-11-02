import unittest
from unittest.mock import Mock, patch, MagicMock
import os
import sys
import requests

# Add src directory to path
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'src'))

from src.check_ip import CheckIP


class TestCheckIP(unittest.TestCase):

    def setUp(self):
        """Set up test fixtures before each test method."""
        # Mock environment variable for all tests
        self.expected_ip = "192.168.1.100"
        self.env_patcher = patch.dict(os.environ, {"EXPECTED_IP": self.expected_ip})
        self.env_patcher.start()
        
        # Mock the Notifier to avoid actual notifications during tests
        self.notifier_patcher = patch('check_ip.Notifier')
        self.mock_notifier_class = self.notifier_patcher.start()
        self.mock_notifier = Mock()
        self.mock_notifier_class.return_value = self.mock_notifier

    def tearDown(self):
        """Clean up after each test method."""
        self.env_patcher.stop()
        self.notifier_patcher.stop()

    def test_init_with_expected_ip_set(self):
        """Test CheckIP initialization when EXPECTED_IP is set."""
        check_ip = CheckIP()
        
        self.assertEqual(check_ip.expected_ip, self.expected_ip)
        self.assertIsNotNone(check_ip.ip_services)
        self.mock_notifier_class.assert_called_once()

    def test_init_without_expected_ip_raises_error(self):
        """Test CheckIP initialization fails when EXPECTED_IP is not set."""
        with patch.dict(os.environ, {}, clear=True):
            with self.assertRaises(ValueError) as context:
                CheckIP()
            
            self.assertIn("EXPECTED_IP environment variable is not set", str(context.exception))

    @patch('check_ip.requests.get')
    def test_get_public_ip_success_first_service(self, mock_get):
        """Test successful IP retrieval from first service."""
        mock_response = Mock()
        mock_response.content.decode.return_value.strip.return_value = "203.0.113.1"
        mock_response.raise_for_status.return_value = None
        mock_get.return_value = mock_response
        
        check_ip = CheckIP()
        result = check_ip.__get_public_ip()
        
        self.assertEqual(result, "203.0.113.1")
        mock_get.assert_called_once_with(check_ip.ip_services[0], timeout=5)

    @patch('check_ip.requests.get')
    def test_get_public_ip_fallback_to_second_service(self, mock_get):
        """Test IP retrieval falls back to second service when first fails."""
        # First call fails, second succeeds
        mock_response_success = Mock()
        mock_response_success.content.decode.return_value.strip.return_value = "203.0.113.2"
        mock_response_success.raise_for_status.return_value = None
        
        mock_get.side_effect = [
            requests.RequestException("First service failed"),
            mock_response_success
        ]
        
        check_ip = CheckIP()
        result = check_ip.__get_public_ip()
        
        self.assertEqual(result, "203.0.113.2")
        self.assertEqual(mock_get.call_count, 2)

    @patch('check_ip.requests.get')
    def test_get_public_ip_all_services_fail(self, mock_get):
        """Test IP retrieval when all services fail."""
        mock_get.side_effect = requests.RequestException("All services failed")
        
        check_ip = CheckIP()
        result = check_ip.__get_public_ip()
        
        self.assertEqual(result, "not_found")
        self.assertEqual(mock_get.call_count, len(check_ip.ip_services))

    def test_is_ip_matching_true(self):
        """Test IP matching when IPs are the same."""
        check_ip = CheckIP()
        result = check_ip.__is_ip_matching("192.168.1.1", "192.168.1.1")
        
        self.assertTrue(result)

    def test_is_ip_matching_false(self):
        """Test IP matching when IPs are different."""
        check_ip = CheckIP()
        result = check_ip.__is_ip_matching("192.168.1.1", "192.168.1.2")
        
        self.assertFalse(result)

    @patch('check_ip.CheckIP.__get_public_ip')
    def test_ip_checker_matching_ip_no_notification(self, mock_get_ip):
        """Test ip_checker when IP matches expected - no notification sent."""
        mock_get_ip.return_value = self.expected_ip
        
        check_ip = CheckIP()
        check_ip.ip_checker()
        
        # Should not send notification when IPs match
        self.mock_notifier.send_pushover_notification.assert_not_called()

    @patch('check_ip.CheckIP._CheckIP__get_public_ip')
    def test_ip_checker_different_ip_sends_notification(self, mock_get_ip):
        """Test ip_checker when IP differs from expected - notification sent."""
        different_ip = "203.0.113.5"
        mock_get_ip.return_value = different_ip
        
        check_ip = CheckIP()
        check_ip.ip_checker()
        
        # Should send notification when IPs don't match
        self.mock_notifier.send_pushover_notification.assert_called_once()
        call_args = self.mock_notifier.send_pushover_notification.call_args
        message = call_args[1]['message']
        self.assertIn(different_ip, message)
        self.assertIn(self.expected_ip, message)

    @patch('check_ip.CheckIP._CheckIP__get_public_ip')
    def test_ip_checker_ip_not_found_raises_exception(self, mock_get_ip):
        """Test ip_checker when IP cannot be determined."""
        mock_get_ip.return_value = "not_found"
        
        check_ip = CheckIP()
        
        with self.assertRaises(Exception) as context:
            check_ip.ip_checker()
        
        self.assertIn("Public IP could not be determined", str(context.exception))

    @patch('check_ip.requests.get')
    def test_get_public_ip_timeout_handling(self, mock_get):
        """Test that timeout is properly set in requests."""
        mock_response = Mock()
        mock_response.content.decode.return_value.strip.return_value = "203.0.113.1"
        mock_response.raise_for_status.return_value = None
        mock_get.return_value = mock_response
        
        check_ip = CheckIP()
        check_ip.__get_public_ip()
        
        # Verify timeout is set to 5 seconds
        mock_get.assert_called_with(check_ip.ip_services[0], timeout=5)

    @patch('check_ip.requests.get')
    def test_get_public_ip_strips_whitespace(self, mock_get):
        """Test that returned IP is properly stripped of whitespace."""
        mock_response = Mock()
        mock_response.content.decode.return_value.strip.return_value = "203.0.113.1"
        mock_response.raise_for_status.return_value = None
        mock_get.return_value = mock_response
        
        check_ip = CheckIP()
        result = check_ip.__get_public_ip()
        
        # Verify strip() was called
        mock_response.content.decode.return_value.strip.assert_called_once()
        self.assertEqual(result, "203.0.113.1")


if __name__ == '__main__':
    unittest.main()
