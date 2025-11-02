import os
import constants as c
import logging
from logging.handlers import RotatingFileHandler
import sys


class Logging:
    def init_logger(self) -> None:
        logger = logging.getLogger()
        log_level = os.environ.get("log_level")
        if log_level is None:
            log_level = logging.INFO
        else:
            log_level = int(log_level)

        self.__set_log_level(logger, log_level)

        logger.addHandler(self.__create_rotating_file_handler())

    def __set_log_level(self, logger: logging.Logger, log_level: int) -> None:
        logger.setLevel(log_level if log_level is not None else logging.INFO)

    def __create_rotating_file_handler(self) -> logging.Handler:
        try:
            file_handler = RotatingFileHandler(
                c.LOG_FILE, maxBytes=5 * 1024 * 1024, backupCount=100
            )
        except OSError as e:
            logging.error(f"Error while initializing logging: {e}")
            sys.exit()

        file_handler.setLevel(logging.DEBUG)
        formatter = logging.Formatter("%(asctime)s - %(levelname)s - %(message)s")
        file_handler.setFormatter(formatter)
        return file_handler

