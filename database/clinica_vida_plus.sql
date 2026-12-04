-- ============================================================
-- CLINICA VIDA+ - estrutura inicial do banco de dados
-- Compatibilidade: MySQL 8.0+ / MariaDB 10.4+ (XAMPP)
-- Baseado na documentacao tecnica fornecida pelo usuario.
-- ATENCAO: executar em ambiente de desenvolvimento. Este script
-- cria um banco novo e NAO apaga bancos ou tabelas existentes.
-- ============================================================

CREATE DATABASE IF NOT EXISTS clinica_vida_plus
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE clinica_vida_plus;

-- ------------------------------------------------------------
-- CAMADA 1 - Tabelas de apoio / cadastros-base
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS convenio (
  id_convenio INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(120) NOT NULL,
  codigo_ans VARCHAR(30) NULL,
  ativo TINYINT(1) NOT NULL DEFAULT 1,
  criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uk_convenio_codigo_ans (codigo_ans),
  KEY idx_convenio_nome (nome)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS forma_pagamento (
  id_forma_pagamento INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(30) NOT NULL,
  ativo TINYINT(1) NOT NULL DEFAULT 1,
  UNIQUE KEY uk_forma_pagamento_nome (nome)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS usuario (
  id_usuario INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(150) NOT NULL,
  email VARCHAR(180) NOT NULL,
  senha_hash VARCHAR(255) NOT NULL,
  algoritmo_hash VARCHAR(40) NOT NULL DEFAULT 'PBKDF2_SHA256',
  salt_senha VARCHAR(255) NOT NULL,
  custo_iteracoes INT UNSIGNED NOT NULL,
  perfil ENUM('ADMIN','MEDICO','SECRETARIA','PACIENTE') NOT NULL,
  ativo TINYINT(1) NOT NULL DEFAULT 1,
  criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  atualizado_em TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uk_usuario_email (email),
  KEY idx_usuario_perfil_ativo (perfil, ativo)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS paciente (
  id_paciente INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(150) NOT NULL,
  cpf CHAR(11) NULL,
  idade SMALLINT UNSIGNED NULL,
  data_nascimento DATE NULL,
  telefone VARCHAR(25) NOT NULL,
  cep CHAR(8) NULL,
  complemento VARCHAR(150) NULL,
  rua VARCHAR(150) NULL,
  bairro VARCHAR(100) NULL,
  latitude DECIMAL(10,7) NULL,
  longitude DECIMAL(10,7) NULL,
  id_convenio INT UNSIGNED NULL,
  documentos_ok TINYINT(1) NOT NULL DEFAULT 0,
  pagamentos_em_dia TINYINT(1) NOT NULL DEFAULT 0,
  ativo TINYINT(1) NOT NULL DEFAULT 1,
  criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  atualizado_em TIMESTAMP NULL DEFAULT NULL ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uk_paciente_cpf (cpf),
  KEY idx_paciente_nome (nome),
  KEY idx_paciente_cep (cep),
  KEY idx_paciente_convenio (id_convenio),
  CONSTRAINT fk_paciente_convenio FOREIGN KEY (id_convenio)
    REFERENCES convenio (id_convenio)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS medico (
  id_medico INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_usuario INT UNSIGNED NULL,
  nome VARCHAR(150) NOT NULL,
  especialidade VARCHAR(100) NOT NULL,
  crm VARCHAR(30) NOT NULL,
  sala_atendimento TINYINT UNSIGNED NOT NULL,
  ativo TINYINT(1) NOT NULL DEFAULT 1,
  criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uk_medico_crm (crm),
  UNIQUE KEY uk_medico_usuario (id_usuario),
  KEY idx_medico_especialidade_ativo (especialidade, ativo),
  CONSTRAINT chk_medico_sala CHECK (sala_atendimento BETWEEN 1 AND 5),
  CONSTRAINT fk_medico_usuario FOREIGN KEY (id_usuario)
    REFERENCES usuario (id_usuario)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- CAMADA 2 - Agenda e agendamento
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS agenda_medico (
  id_agenda_medico INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_medico INT UNSIGNED NOT NULL,
  data_agenda DATE NOT NULL,
  hora_inicio TIME NOT NULL,
  hora_fim TIME NOT NULL,
  sala_atendimento TINYINT UNSIGNED NOT NULL,
  disponivel TINYINT(1) NOT NULL DEFAULT 1,
  criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_agenda_data_horario (data_agenda, hora_inicio, hora_fim),
  KEY idx_agenda_medico_data (id_medico, data_agenda),
  CONSTRAINT chk_agenda_sala CHECK (sala_atendimento BETWEEN 1 AND 5),
  CONSTRAINT chk_agenda_horario CHECK (hora_fim > hora_inicio),
  CONSTRAINT fk_agenda_medico_medico FOREIGN KEY (id_medico)
    REFERENCES medico (id_medico)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS agendamento (
  id_agendamento INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_paciente INT UNSIGNED NOT NULL,
  id_medico INT UNSIGNED NOT NULL,
  id_agenda_medico INT UNSIGNED NULL,
  data_consulta DATE NOT NULL,
  hora_consulta TIME NOT NULL,
  data_hora_agendamento DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  status_agendamento ENUM('Agendado','Confirmado','Realizado','Cancelado') NOT NULL DEFAULT 'Agendado',
  valor_previsto DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  observacoes VARCHAR(500) NULL,
  KEY idx_agendamento_data (data_consulta),
  KEY idx_agendamento_status (status_agendamento),
  KEY idx_agendamento_paciente_data (id_paciente, data_consulta),
  KEY idx_agendamento_medico_data (id_medico, data_consulta),
  CONSTRAINT fk_agendamento_paciente FOREIGN KEY (id_paciente)
    REFERENCES paciente (id_paciente)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_agendamento_medico FOREIGN KEY (id_medico)
    REFERENCES medico (id_medico)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_agendamento_agenda FOREIGN KEY (id_agenda_medico)
    REFERENCES agenda_medico (id_agenda_medico)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- CAMADA 3 - Controle de acesso e seguranca
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS historico_senha_usuario (
  id_historico_senha INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_usuario INT UNSIGNED NOT NULL,
  senha_hash VARCHAR(255) NOT NULL,
  algoritmo_hash VARCHAR(40) NOT NULL DEFAULT 'PBKDF2_SHA256',
  salt_senha VARCHAR(255) NOT NULL,
  custo_iteracoes INT UNSIGNED NOT NULL,
  motivo_alteracao VARCHAR(100) NOT NULL,
  alterada_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_historico_senha_usuario_data (id_usuario, alterada_em),
  CONSTRAINT fk_historico_senha_usuario FOREIGN KEY (id_usuario)
    REFERENCES usuario (id_usuario)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS chave_permissao (
  id_chave_permissao INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  codigo_chave VARCHAR(100) NOT NULL,
  escopo_recurso VARCHAR(180) NOT NULL,
  apenas_perfil_permitido ENUM('ADMIN','MEDICO','SECRETARIA','PACIENTE') NOT NULL,
  ativo TINYINT(1) NOT NULL DEFAULT 1,
  UNIQUE KEY uk_chave_codigo (codigo_chave)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS usuario_chave_permissao (
  id_usuario_chave INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_usuario INT UNSIGNED NOT NULL,
  id_chave_permissao INT UNSIGNED NOT NULL,
  token_chave_hash VARCHAR(255) NOT NULL,
  concedida_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  expira_em DATETIME NULL,
  ativa TINYINT(1) NOT NULL DEFAULT 1,
  KEY idx_usuario_chave_vigencia (id_usuario, ativa, expira_em),
  UNIQUE KEY uk_usuario_chave (id_usuario, id_chave_permissao),
  CONSTRAINT fk_usuario_chave_usuario FOREIGN KEY (id_usuario)
    REFERENCES usuario (id_usuario)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_usuario_chave_chave FOREIGN KEY (id_chave_permissao)
    REFERENCES chave_permissao (id_chave_permissao)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS log_acesso_restrito (
  id_log_acesso BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_usuario INT UNSIGNED NULL,
  id_chave_permissao INT UNSIGNED NULL,
  codigo_chave VARCHAR(100) NULL,
  recurso_acessado VARCHAR(180) NOT NULL,
  resultado ENUM('PERMITIDO','NEGADO') NOT NULL,
  motivo VARCHAR(255) NULL,
  data_hora_evento DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_log_usuario_data (id_usuario, data_hora_evento),
  KEY idx_log_data_resultado (data_hora_evento, resultado),
  CONSTRAINT fk_log_acesso_usuario FOREIGN KEY (id_usuario)
    REFERENCES usuario (id_usuario)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_log_acesso_chave FOREIGN KEY (id_chave_permissao)
    REFERENCES chave_permissao (id_chave_permissao)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS controle_acesso_atendimento (
  id_controle_acesso BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_paciente INT UNSIGNED NOT NULL,
  id_agendamento INT UNSIGNED NULL,
  tipo_atendimento ENUM('CONSULTA_NORMAL','EMERGENCIA') NOT NULL,
  var_a_agendamento_marcado TINYINT(1) NOT NULL DEFAULT 0,
  var_b_documentos_ok TINYINT(1) NOT NULL DEFAULT 0,
  var_c_medico_disponivel TINYINT(1) NOT NULL DEFAULT 0,
  var_d_pagamentos_em_dia TINYINT(1) NOT NULL DEFAULT 0,
  atendimento_liberado TINYINT(1) NOT NULL DEFAULT 0,
  data_hora_avaliacao DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_controle_paciente (id_paciente),
  KEY idx_controle_data (data_hora_avaliacao),
  CONSTRAINT fk_controle_paciente FOREIGN KEY (id_paciente)
    REFERENCES paciente (id_paciente)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_controle_agendamento FOREIGN KEY (id_agendamento)
    REFERENCES agendamento (id_agendamento)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- CAMADA 4 - Atendimento clinico e exames
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS atendimento (
  id_atendimento INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_agendamento INT UNSIGNED NULL,
  id_paciente INT UNSIGNED NOT NULL,
  id_medico INT UNSIGNED NOT NULL,
  data_hora_atendimento DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  queixa_principal TEXT NULL,
  evolucao_clinica TEXT NULL,
  prescricao TEXT NULL,
  cid_10 VARCHAR(10) NULL,
  KEY idx_atendimento_paciente_data (id_paciente, data_hora_atendimento),
  KEY idx_atendimento_medico_data (id_medico, data_hora_atendimento),
  CONSTRAINT fk_atendimento_agendamento FOREIGN KEY (id_agendamento)
    REFERENCES agendamento (id_agendamento)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_atendimento_paciente FOREIGN KEY (id_paciente)
    REFERENCES paciente (id_paciente)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_atendimento_medico FOREIGN KEY (id_medico)
    REFERENCES medico (id_medico)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS exame (
  id_exame INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_atendimento INT UNSIGNED NULL,
  id_agendamento INT UNSIGNED NULL,
  id_paciente INT UNSIGNED NOT NULL,
  id_medico INT UNSIGNED NULL,
  codigo_referencia VARCHAR(50) NULL,
  nome_exame VARCHAR(150) NOT NULL,
  preco DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  data_solicitacao DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  status_exame ENUM('Solicitado','Agendado','Realizado','Cancelado') NOT NULL DEFAULT 'Solicitado',
  KEY idx_exame_paciente_data (id_paciente, data_solicitacao),
  KEY idx_exame_status (status_exame),
  CONSTRAINT fk_exame_atendimento FOREIGN KEY (id_atendimento)
    REFERENCES atendimento (id_atendimento)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_exame_agendamento FOREIGN KEY (id_agendamento)
    REFERENCES agendamento (id_agendamento)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_exame_paciente FOREIGN KEY (id_paciente)
    REFERENCES paciente (id_paciente)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_exame_medico FOREIGN KEY (id_medico)
    REFERENCES medico (id_medico)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- CAMADA 5 - Financeiro
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS movimentacao_financeira (
  id_movimentacao BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_forma_pagamento INT UNSIGNED NOT NULL,
  id_atendimento INT UNSIGNED NULL,
  id_agendamento INT UNSIGNED NULL,
  tipo_movimentacao ENUM('ENTRADA','SAIDA') NOT NULL,
  valor DECIMAL(12,2) NOT NULL,
  data_movimentacao DATE NOT NULL,
  hora_movimentacao TIME NOT NULL,
  numero_comprovante VARCHAR(80) NULL,
  descricao VARCHAR(255) NULL,
  criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_financeiro_data (data_movimentacao),
  KEY idx_financeiro_tipo_data (tipo_movimentacao, data_movimentacao),
  CONSTRAINT chk_financeiro_valor CHECK (valor >= 0),
  CONSTRAINT fk_financeiro_forma FOREIGN KEY (id_forma_pagamento)
    REFERENCES forma_pagamento (id_forma_pagamento)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_financeiro_atendimento FOREIGN KEY (id_atendimento)
    REFERENCES atendimento (id_atendimento)
    ON UPDATE CASCADE ON DELETE SET NULL,
  CONSTRAINT fk_financeiro_agendamento FOREIGN KEY (id_agendamento)
    REFERENCES agendamento (id_agendamento)
    ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- CAMADA 6 - Backup e contingencia
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS registro_backup_nuvem (
  id_registro_backup BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  tipo_gatilho VARCHAR(80) NOT NULL,
  provedor_nuvem VARCHAR(100) NOT NULL,
  bucket_ou_cofre VARCHAR(180) NOT NULL,
  caminho_arquivo_remoto VARCHAR(500) NOT NULL,
  hash_sha256 CHAR(64) NOT NULL,
  ponto_recuperacao_rpo_min INT UNSIGNED NULL,
  data_hora_backup DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  status_backup ENUM('SUCESSO','FALHA','EM_PROCESSAMENTO') NOT NULL DEFAULT 'EM_PROCESSAMENTO',
  KEY idx_backup_data_status (data_hora_backup, status_backup)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS evento_contingencia_catastrofe (
  id_evento_contingencia BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  tipo_catastrofe VARCHAR(120) NOT NULL,
  severidade ENUM('BAIXA','MEDIA','ALTA','CRITICA') NOT NULL,
  data_hora_ocorrencia DATETIME NOT NULL,
  data_hora_recuperacao DATETIME NULL,
  modo_operacao_emergencia TINYINT(1) NOT NULL DEFAULT 0,
  acoes_executadas TEXT NULL,
  criado_em TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_contingencia_ocorrencia (data_hora_ocorrencia)
) ENGINE=InnoDB;

-- ------------------------------------------------------------
-- CAMADA 7 - Dados iniciais de referencia
-- ------------------------------------------------------------

INSERT IGNORE INTO forma_pagamento (nome) VALUES
  ('DINHEIRO'), ('CARTAO'), ('PIX'), ('CONVENIO');

INSERT IGNORE INTO chave_permissao
  (codigo_chave, escopo_recurso, apenas_perfil_permitido, ativo)
VALUES
  ('CHAVE_PRONTUARIO_MEDICO', 'vw_prontuario_clinico_medico', 'MEDICO', 1),
  ('CHAVE_FINANCEIRO_ENTRADA_SAIDA_SEC', 'vw_relatorio_entrada_saida_pagamento', 'SECRETARIA', 1),
  ('CHAVE_BACKUP_NUVEM_CATASTROFE', 'registro_backup_nuvem/evento_contingencia_catastrofe', 'ADMIN', 1);

-- ------------------------------------------------------------
-- CAMADA 8 - Views (relatorios)
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW vw_prontuario_clinico_medico AS
SELECT
  a.id_atendimento,
  a.id_agendamento,
  a.id_paciente,
  p.nome AS nome_paciente,
  a.id_medico,
  m.nome AS nome_medico,
  DATE_FORMAT(a.data_hora_atendimento, '%d/%m/%Y %H:%i') AS data_hora_formatada,
  a.cid_10,
  a.queixa_principal,
  a.evolucao_clinica,
  a.prescricao
FROM atendimento AS a
INNER JOIN paciente AS p ON p.id_paciente = a.id_paciente
INNER JOIN medico AS m ON m.id_medico = a.id_medico;

CREATE OR REPLACE VIEW vw_relatorio_entrada_saida_pagamento AS
SELECT
  mf.data_movimentacao,
  fp.nome AS forma_pagamento,
  SUM(CASE WHEN mf.tipo_movimentacao = 'ENTRADA' THEN mf.valor ELSE 0 END) AS total_entradas,
  SUM(CASE WHEN mf.tipo_movimentacao = 'SAIDA' THEN mf.valor ELSE 0 END) AS total_saidas,
  SUM(CASE WHEN mf.tipo_movimentacao = 'ENTRADA' THEN mf.valor ELSE -mf.valor END) AS saldo_liquido,
  COUNT(*) AS qtd_lancamentos
FROM movimentacao_financeira AS mf
INNER JOIN forma_pagamento AS fp ON fp.id_forma_pagamento = mf.id_forma_pagamento
WHERE fp.nome IN ('DINHEIRO','CARTAO','PIX')
GROUP BY mf.data_movimentacao, fp.nome;

CREATE OR REPLACE VIEW vw_estatisticas_pacientes AS
SELECT
  COUNT(*) AS total_pacientes,
  ROUND(AVG(COALESCE(idade, TIMESTAMPDIFF(YEAR, data_nascimento, CURDATE()))), 2) AS idade_media,
  (SELECT nome FROM paciente
   WHERE ativo = 1 AND (idade IS NOT NULL OR data_nascimento IS NOT NULL)
   ORDER BY COALESCE(idade, TIMESTAMPDIFF(YEAR, data_nascimento, CURDATE())) ASC,
            data_nascimento DESC, id_paciente ASC LIMIT 1) AS paciente_mais_novo,
  (SELECT nome FROM paciente
   WHERE ativo = 1 AND (idade IS NOT NULL OR data_nascimento IS NOT NULL)
   ORDER BY COALESCE(idade, TIMESTAMPDIFF(YEAR, data_nascimento, CURDATE())) DESC,
            data_nascimento ASC, id_paciente ASC LIMIT 1) AS paciente_mais_velho
FROM paciente
WHERE ativo = 1;

-- ------------------------------------------------------------
-- CONSULTAS DE CONFERENCIA
-- ------------------------------------------------------------
SHOW TABLES;
SELECT * FROM vw_estatisticas_pacientes;

-- Exemplo da regra booleana (a avaliacao oficial tambem deve ocorrer
-- no backend Python, conforme a documentacao):
-- Consulta normal: B AND C AND (A OR D)
-- Emergencia:      C AND (B OR D)
