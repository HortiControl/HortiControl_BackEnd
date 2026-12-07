-- ==============================================================================
-- Seed Inicial - HortiControl (MySQL 8.0 - UTF-8 / utf8mb4)
-- Executado automaticamente na primeira subida do container mysql-db.
-- ==============================================================================
-- Login inicial:
--   E-mail: admin@horticontrol.com
--   Senha:  Horti@2026
-- ==============================================================================

SET NAMES utf8mb4;
SET CHARACTER SET utf8mb4;

CREATE DATABASE IF NOT EXISTS horticontrol
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

CREATE DATABASE IF NOT EXISTS horticontrol_export
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE horticontrol;

CREATE TABLE IF NOT EXISTS usuario (
    idUsuario BIGINT NOT NULL AUTO_INCREMENT,
    nome VARCHAR(255) NOT NULL,
    email VARCHAR(255) NOT NULL,
    telefone VARCHAR(11) NULL,
    senha VARCHAR(255) NOT NULL,
    PRIMARY KEY (idUsuario),
    UNIQUE KEY uk_usuario_email (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS mercado (
    idMercado BIGINT NOT NULL AUTO_INCREMENT,
    nome VARCHAR(50) NOT NULL,
    tipoMercado VARCHAR(20) NOT NULL,
    cep VARCHAR(9) NOT NULL,
    numero VARCHAR(10) NOT NULL,
    PRIMARY KEY (idMercado)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS produto (
    idProduto BIGINT NOT NULL AUTO_INCREMENT,
    nome VARCHAR(45) NOT NULL,
    preco DECIMAL(10, 2) NOT NULL,
    tipoEmbalagem VARCHAR(45) NOT NULL,
    tipoProduto VARCHAR(45) NOT NULL,
    PRIMARY KEY (idProduto)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS pedido (
    idPedido BIGINT NOT NULL AUTO_INCREMENT,
    dataSolicitacao DATE NOT NULL,
    valorTotal DECIMAL(10, 2) NOT NULL,
    statusPedido VARCHAR(15) NOT NULL,
    valorPago DECIMAL(10, 2) NOT NULL DEFAULT 0.00,
    fkMercado BIGINT NOT NULL,
    PRIMARY KEY (idPedido),
    CONSTRAINT fk_pedido_mercado FOREIGN KEY (fkMercado) REFERENCES mercado (idMercado)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS itensPedido (
    idItensPedido BIGINT NOT NULL AUTO_INCREMENT,
    quantidade INT NOT NULL,
    precoUnitario DECIMAL(10, 2) NOT NULL,
    subTotal DECIMAL(10, 2) NOT NULL,
    fkPedido BIGINT NOT NULL,
    fkProduto BIGINT NOT NULL,
    PRIMARY KEY (idItensPedido),
    CONSTRAINT fk_itens_pedido FOREIGN KEY (fkPedido) REFERENCES pedido (idPedido) ON DELETE CASCADE,
    CONSTRAINT fk_itens_produto FOREIGN KEY (fkProduto) REFERENCES produto (idProduto)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Usuario inicial (BCrypt para: Horti@2026)
INSERT INTO usuario (idUsuario, nome, email, telefone, senha) VALUES
  (1, 'Admin HortiControl', 'admin@horticontrol.com', '11999998888', '$2a$10$GUpcoOwcaklhtp94Ko1GuOy9ILivPmq9oKWcZuOYrXTeSyBr6aC6C')
ON DUPLICATE KEY UPDATE
  nome = VALUES(nome),
  telefone = VALUES(telefone),
  senha = VALUES(senha);

-- Mercados iniciais (ON DUPLICATE KEY UPDATE corrige acentos caso ja existam)
INSERT INTO mercado (idMercado, nome, tipoMercado, cep, numero) VALUES
  (1, 'Sacolão Alto Tietê', 'NORMAL', '08710-100', '245'),
  (2, 'Supermercado Verde Vale', 'CONSIGNADO', '08674-020', '1180'),
  (3, 'Empório Hortifrúti Central', 'NORMAL', '08780-040', '89'),
  (4, 'Mercado Bela Vista', 'CONSIGNADO', '08570-000', '512')
ON DUPLICATE KEY UPDATE
  nome = VALUES(nome);

-- Produtos iniciais (ON DUPLICATE KEY UPDATE corrige acentos caso ja existam)
INSERT INTO produto (idProduto, nome, preco, tipoEmbalagem, tipoProduto) VALUES
  (1, 'Alface Crespa Higienizada', 6.50, 'BANDEJA', 'PRE_LAVADO'),
  (2, 'Rúcula Selecionada', 7.20, 'BANDEJA', 'PRE_LAVADO'),
  (3, 'Cheiro-Verde Picado', 4.80, 'POTE', 'PRE_LAVADO'),
  (4, 'Couve Manteiga Fatiada', 5.90, 'SACO', 'PRE_LAVADO'),
  (5, 'Alface Americana In Natura', 4.20, 'SACO', 'NAO_LAVADO'),
  (6, 'Brócolis Ninja Fresco', 8.50, 'BANDEJA', 'NAO_LAVADO')
ON DUPLICATE KEY UPDATE
  nome = VALUES(nome);

-- Pedidos iniciais (Ativos e Concluídos)
INSERT IGNORE INTO pedido (idPedido, dataSolicitacao, valorTotal, statusPedido, valorPago, fkMercado) VALUES
  (1, CURDATE(), 319.00, 'ATIVO', 150.00, 1),
  (2, DATE_SUB(CURDATE(), INTERVAL 1 DAY), 261.00, 'ATIVO', 0.00, 2),
  (3, DATE_SUB(CURDATE(), INTERVAL 3 DAY), 416.00, 'CONCLUIDO', 416.00, 3),
  (4, DATE_SUB(CURDATE(), INTERVAL 6 DAY), 295.00, 'CONCLUIDO', 295.00, 4);

-- Itens dos Pedidos iniciais
INSERT IGNORE INTO itensPedido (idItensPedido, quantidade, precoUnitario, subTotal, fkPedido, fkProduto) VALUES
  (1, 30, 6.50, 195.00, 1, 1),
  (2, 20, 4.80, 96.00, 1, 3),
  (3, 4, 7.00, 28.00, 1, 2),
  (4, 25, 7.20, 180.00, 2, 2),
  (5, 15, 5.40, 81.00, 2, 4),
  (6, 40, 6.50, 260.00, 3, 1),
  (7, 20, 7.80, 156.00, 3, 6),
  (8, 50, 5.90, 295.00, 4, 4);
