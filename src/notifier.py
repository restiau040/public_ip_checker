import requests
import os
import logging
import constants as c


class Notifier:

    def send_pushover_notification(self, message: str) -> None:
        pushover_token = os.environ.get("PUSHOVER_TOKEN")
        pushover_user = os.environ.get("PUSHOVER_USER_KEY")
        if not pushover_token or not pushover_user:
            logging.error("Pushover credentials are not set.")
            return

        payload = {
            "token": pushover_token,
            "user": pushover_user,
            "message": message
        }

        try:
            response = requests.post(f"{c.PUSHOVER_URI}", data=payload)
            response.raise_for_status()
            logging.info("Pushover notification sent successfully.")
        except requests.RequestException as e:
            logging.error(f"Failed to send Pushover notification: {e}")
        