from notifier import Notifier
from typing import Optional
import requests
import constants as c
import logging
import os


class CheckIP:

    def __init__(self) -> None:
        self.ip_services = c.PUBLIC_IP_SERVICES
        self.expected_ip = os.environ.get("EXPECTED_IP")
        if not self.expected_ip:
            logging.error("EXPECTED_IP environment variable is not set.")
            raise ValueError("EXPECTED_IP environment variable is not set.")
        self.notifier = Notifier()

    def ip_checker(self) -> None:
        public_ip = self.__get_public_ip()
        if public_ip == "not_found":
            logging.error("Public IP could not be determined.")
            raise Exception("Public IP could not be determined.")
        if self.__is_ip_matching(self.expected_ip, public_ip):  # type: ignore
            logging.info("IP check passed.")
        else:
            logging.error("IP check failed.")
            self.notifier.send_pushover_notification(
                message=f"""Public IP has changed to: {public_ip}, \
                    expected was: {self.expected_ip}"""
            )

    def __get_public_ip(self) -> Optional[str]:
        """
        Retrieve the current public IP address.
        
        Returns:
            str: The public IP address, or None if unable to retrieve
        """
        for service in self.ip_services:
            try:
                response = requests.get(service, timeout=5)
                response.raise_for_status()
                public_ip = response.content.decode().strip()
                logging.info(f"Retrieved public IP from {service}: {public_ip}")
                return public_ip
            except requests.RequestException:
                continue
        logging.warning("Failed to retrieve IP from any service.")
        return "not_found"


    def __is_ip_matching(self, expected_ip: str, observed_ip: str) -> bool:
        if expected_ip == observed_ip:
            logging.info("The observed IP matches the expected IP.")
            return True
        else:
            logging.warning(
                f"The observed IP ({observed_ip}) does not match the expected IP ({expected_ip})."
            )
            return False 
