from log import Logging
from check_ip import CheckIP
from dotenv import load_dotenv
import logging


def main():
    cip = CheckIP()
    cip.ip_checker()

if __name__ == "__main__":
    Logging().init_logger()
    logging.info("Starting Public IP Checker")
    load_dotenv()
    logging.info("Loaded environment variables")
    main()
    logging.info("Finished Public IP Checker")