CREATE TABLE IF NOT EXISTS `zyra_banking_accounts` (
  `id` VARCHAR(32) NOT NULL,
  `owner` VARCHAR(64) NOT NULL,
  `name` VARCHAR(64) NOT NULL,
  `balance` DOUBLE NOT NULL DEFAULT 0,
  `type` VARCHAR(32) NOT NULL DEFAULT 'personal',
  `shared` TINYINT(1) NOT NULL DEFAULT 0,
  `is_default` TINYINT(1) NOT NULL DEFAULT 0,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `owner_idx` (`owner`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `zyra_banking_members` (
  `account_id` VARCHAR(32) NOT NULL,
  `identifier` VARCHAR(64) NOT NULL,
  `name` VARCHAR(64) NOT NULL,
  `role` VARCHAR(32) NOT NULL DEFAULT 'contributor',
  PRIMARY KEY (`account_id`, `identifier`),
  KEY `identifier_idx` (`identifier`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `zyra_banking_transactions` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `account_id` VARCHAR(32) NOT NULL,
  `type` VARCHAR(32) NOT NULL,
  `amount` DOUBLE NOT NULL,
  `account_name` VARCHAR(64) DEFAULT NULL,
  `reason` VARCHAR(255) DEFAULT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `account_idx` (`account_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
