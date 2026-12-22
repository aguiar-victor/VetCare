DROP DATABASE IF EXISTS vetcareDB;
CREATE DATABASE vetcareDB;
USE vetcareDB;

-- TABELAS DE ENDEREÇAMENTO

CREATE TABLE estados (
    id_estado INT AUTO_INCREMENT PRIMARY KEY,
    nome_estado VARCHAR(50) NOT NULL,
    uf CHAR(2) NOT NULL UNIQUE
);

CREATE TABLE cidades (
    id_cidade INT AUTO_INCREMENT PRIMARY KEY,
    nome_cidade VARCHAR(100) NOT NULL,
    id_estado INT NOT NULL,
    FOREIGN KEY (id_estado) REFERENCES estados (id_estado)
);

CREATE TABLE ceps (
    cep VARCHAR(10) PRIMARY KEY,
    logradouro VARCHAR(150) NOT NULL,
    bairro VARCHAR(50) NOT NULL,
    id_cidade INT NOT NULL,
    FOREIGN KEY (id_cidade) REFERENCES cidades (id_cidade)
);


-- TABELA DE TUTORES E CONTATOS

CREATE TABLE tutores (
    id_tutor INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    cpf VARCHAR(14) NOT NULL UNIQUE,
    cep VARCHAR(10),
    numero VARCHAR(20),
    complemento VARCHAR(50),
    criado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (cep) REFERENCES ceps (cep)
);

-- E-MAILS DOS TUTORES
CREATE TABLE tutores_emails (
    id_email INT AUTO_INCREMENT PRIMARY KEY,
    id_tutor INT NOT NULL,
    email VARCHAR(100) NOT NULL,
    FOREIGN KEY (id_tutor) REFERENCES tutores (id_tutor) ON DELETE CASCADE
);

-- TELEFONES DOS TUTORES
CREATE TABLE tutores_telefones (
    id_telefone INT AUTO_INCREMENT PRIMARY KEY,
    id_tutor INT NOT NULL,
    telefone VARCHAR(20) NOT NULL,
    tipo ENUM('CELULAR', 'RESIDENCIAL', 'COMERCIAL', 'WHATSAPP') DEFAULT 'CELULAR',
    FOREIGN KEY (id_tutor) REFERENCES tutores (id_tutor) ON DELETE CASCADE
);

-- TABELA DE TERMOS DE CONSENTIMENTO
CREATE TABLE termos_consentimento (
    id_termo INT AUTO_INCREMENT PRIMARY KEY,
    id_tutor INT NOT NULL,
    tipo_termo ENUM('CIRURGIA', 'ANESTESIA', 'INTERNACAO', 'GERAL') NOT NULL,
    hash_assinatura VARCHAR(64),
    termo_aceito BOOLEAN NOT NULL DEFAULT FALSE,
    data_assinatura TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    ip_assinatura VARCHAR(45) DEFAULT 'Não identificado',
    FOREIGN KEY (id_tutor) REFERENCES tutores (id_tutor) ON DELETE CASCADE
);


-- TABELA DE PETS E SUAS ESPECIFICIDADES CLÍNICAS

CREATE TABLE pets (
    id_pet INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(50) NOT NULL,
    data_nascimento DATE NOT NULL,
    especie VARCHAR(30) NOT NULL,
    raca VARCHAR(50),
    sexo CHAR(1),
    peso DECIMAL(5,2),
    cor VARCHAR(30),
    castrado BOOLEAN NOT NULL DEFAULT FALSE
);

-- VÍNCULO TUTOR x PET (N:N - 3FN)
CREATE TABLE tutores_pets (
    id_tutor INT NOT NULL,
    id_pet INT NOT NULL,
    parentesco VARCHAR(30) NOT NULL,
    is_principal BOOLEAN NOT NULL DEFAULT FALSE,
    PRIMARY KEY (id_tutor, id_pet),
    FOREIGN KEY (id_tutor) REFERENCES tutores (id_tutor) ON DELETE CASCADE,
    FOREIGN KEY (id_pet) REFERENCES pets (id_pet) ON DELETE CASCADE
);

-- ALERGIAS
CREATE TABLE alergias (
    id_alergia INT AUTO_INCREMENT PRIMARY KEY,
    descricao VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE pets_alergias (
    id_pet INT NOT NULL,
    id_alergia INT NOT NULL,
    observacao VARCHAR(150),
    gravidade VARCHAR(20),
    PRIMARY KEY (id_pet, id_alergia),
    FOREIGN KEY (id_pet) REFERENCES pets (id_pet) ON DELETE CASCADE,
    FOREIGN KEY (id_alergia) REFERENCES alergias (id_alergia) ON DELETE CASCADE
);

-- CONDIÇÕES MÉDICAS
CREATE TABLE condicoes_medicas (
    id_condicao INT AUTO_INCREMENT PRIMARY KEY,
    descricao VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE pets_condicoes (
    id_pet INT NOT NULL,
    id_condicao INT NOT NULL,
    diagnostico VARCHAR(150),
    data_registro DATE NOT NULL,
    PRIMARY KEY (id_pet, id_condicao),
    FOREIGN KEY (id_pet) REFERENCES pets (id_pet) ON DELETE CASCADE,
    FOREIGN KEY (id_condicao) REFERENCES condicoes_medicas (id_condicao) ON DELETE CASCADE
);


-- TABELA DE VETERINÁRIOS

CREATE TABLE veterinarios (
    id_veterinario INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    especialidade VARCHAR(100),
    telefone VARCHAR(20),
    email VARCHAR(100)
);


-- TABELA DE CONSULTAS E ATENDIMENTOS (CHECK-IN / CHECK-OUT)

CREATE TABLE consultas_atendimentos (
    id_atendimento INT AUTO_INCREMENT PRIMARY KEY,
    id_pet INT NOT NULL,
    id_veterinario INT NOT NULL,
    id_tutor_responsavel INT NOT NULL,
    data_hora_entrada DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    data_hora_saida DATETIME NULL,
    status ENUM('AGENDADO', 'EM_ATENDIMENTO', 'FINALIZADO') NOT NULL DEFAULT 'AGENDADO',
    triagem_urgencia VARCHAR(20),
    peso_atual DECIMAL(5,2),
    motivo TEXT,
    FOREIGN KEY (id_pet) REFERENCES pets (id_pet),
    FOREIGN KEY (id_veterinario) REFERENCES veterinarios (id_veterinario),
    FOREIGN KEY (id_tutor_responsavel) REFERENCES tutores (id_tutor)
);

-- ÍNDICES PARA OTIMIZAÇÃO DE BUSCA E EMERGÊNCIA
CREATE INDEX idx_tutores_cpf ON tutores (cpf);
CREATE INDEX idx_pets_nome ON pets (nome);
CREATE INDEX idx_atendimentos_status ON consultas_atendimentos (status, id_veterinario);


-- ETAPA 1: EVOLUÇÃO DA ESTRUTURA DO BANCO (ALTER TABLE)


-- Regra de negócio 1 (Tabela: veterinarios):
-- Inclusão do registro profissional obrigatório (CRMV único) e controle de
-- cadastro ativo/inativo para preservar o histórico de atendimentos realizados.
ALTER TABLE veterinarios
    ADD COLUMN crmv VARCHAR(20) NOT NULL UNIQUE,
    ADD COLUMN ativo BOOLEAN NOT NULL DEFAULT TRUE;

-- Regra de negócio 2 (Tabela: pets):
-- Inativação lógica de cadastros de pets (preservando o histórico clínico) e
-- registro automático da data da última atualização cadastral para auditoria.
ALTER TABLE pets
    ADD COLUMN ativo BOOLEAN NOT NULL DEFAULT TRUE,
    ADD COLUMN data_ultima_atualizacao TIMESTAMP
        DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP;
