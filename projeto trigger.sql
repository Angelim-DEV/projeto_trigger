CREATE DATABASE IF NOT EXISTS empresa_trigger_aula;
USE empresa_trigger_aula;
CREATE TABLE produto (
 id_produto INT PRIMARY KEY,
 nome VARCHAR(80) NOT NULL,
 preco DECIMAL(10,2) NOT NULL,
 estoque INT NOT NULL
) ENGINE = InnoDB;
CREATE TABLE item_pedido (
 id_item INT AUTO_INCREMENT PRIMARY KEY,
 id_produto INT NOT NULL,
 quantidade INT NOT NULL,
 FOREIGN KEY (id_produto) REFERENCES produto (id_produto)
) ENGINE = InnoDB;
CREATE TABLE historico_preco (
 id_historico INT AUTO_INCREMENT PRIMARY KEY,
 id_produto INT NOT NULL,
 preco_anterior DECIMAL(10,2) NOT NULL,
 preco_novo DECIMAL(10,2) NOT NULL,
 alterado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE = InnoDB;
INSERT INTO produto (id_produto, nome, preco, estoque) VALUES
 (1, 'Mouse USB', 50.00, 10),
 (2, 'Teclado USB', 90.00, 5);
 
 DELIMITER $$
CREATE TRIGGER trg_item_bi_validar_quantidade
BEFORE INSERT ON item_pedido
FOR EACH ROW
BEGIN
 IF NEW.quantidade <= 0 THEN
 SIGNAL SQLSTATE '45000'
 SET MESSAGE_TEXT = 'A quantidade deve ser maior que zero.';
 END IF;
END$$
CREATE TRIGGER trg_item_ai_baixar_estoque
AFTER INSERT ON item_pedido
FOR EACH ROW
BEGIN
 UPDATE produto
 SET estoque = estoque - NEW.quantidade
 WHERE id_produto = NEW.id_produto
 AND estoque >= NEW.quantidade;
 IF ROW_COUNT() = 0 THEN
 SIGNAL SQLSTATE '45000'
 SET MESSAGE_TEXT = 'Estoque insuficiente para o produto.';
 END IF;
END$$
DELIMITER ;

-- Teste 1
INSERT INTO item_pedido (id_produto, quantidade) VALUES (1, 3);
-- Teste 2
-- INSERT INTO item_pedido (id_produto, quantidade) VALUES (1, 8); (erro)
-- Teste 3
-- INSERT INTO item_pedido (id_produto, quantidade) VALUES (1, 0); (erro)
SELECT * FROM produto ORDER BY id_produto;
SELECT * FROM item_pedido ORDER BY id_item;

DELIMITER $$
CREATE TRIGGER trg_produto_au_historico_preco
AFTER UPDATE ON produto
FOR EACH ROW
BEGIN
 IF OLD.preco <> NEW.preco THEN
 INSERT INTO historico_preco (
 id_produto, preco_anterior, preco_novo
 )
 VALUES (NEW.id_produto, OLD.preco, NEW.preco);
 END IF;
END$$
DELIMITER ;
UPDATE produto SET preco = 55.00 WHERE id_produto = 1;
UPDATE produto SET preco = 55.00 WHERE id_produto = 1;
UPDATE produto SET estoque = estoque + 2 WHERE id_produto = 1;
SELECT * FROM historico_preco ORDER BY id_historico;
SHOW TRIGGERS;

-- exercício 1 (devolução ao estoque)
DELIMITER $$
CREATE TRIGGER trg_item_ad_devolver_estoque
AFTER DELETE ON item_pedido
FOR EACH ROW
BEGIN
    UPDATE produto
    SET estoque = estoque + OLD.quantidade
    WHERE id_produto = OLD.id_produto;
END$$
DELIMITER ;

DELETE FROM item_pedido WHERE id_item = 1;
SELECT * FROM produto;

-- exercício 2 (inserção de várias linhas) (erro esperado)
INSERT INTO item_pedido (id_produto, quantidade)
VALUES
(1, 1),
(2, 6);

SELECT * FROM produto;
SELECT * FROM item_pedido;

-- exercício 3 (transação)
START TRANSACTION;
UPDATE produto
SET preco = 60.00
WHERE id_produto = 1;
SELECT * FROM historico_preco;
ROLLBACK;

SELECT * FROM produto;
SELECT * FROM historico_preco;

/*pergunta de fechamento: Se a exclusão de um pedido remover seus itens por ON DELETE CASCADE, a trigger de
devolução será executada? Qual seria o efeito no estoque?*/

/*Não, quando um pedido é excluído por meio do on delete cascade, os itens relacionados também são excluídos automaticamente, mas a trigger AFTER DELETE não é executada nesse caso.
Assim, as quantidades não são devolvidas ao estoque automaticamente. (Mysql trata o on delete cascade como uma exclusão automática interna, e não como um DELETE comum executado diretamente na tabela. 
Por isso, ele não aciona triggers nessa operação.