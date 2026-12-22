USE vetcareDB;


-- CARGA INICIAL: ENDEREÇAMENTO (Estados -> Cidades -> CEPs).

INSERT INTO estados (id_estado, nome_estado, uf) VALUES
(1, 'São Paulo', 'SP'),
(2, 'Minas Gerais', 'MG');

INSERT INTO cidades (id_cidade, nome_cidade, id_estado) VALUES
(1, 'Campinas', 1),
(2, 'Ribeirão Preto', 1),
(3, 'Belo Horizonte', 2);

INSERT INTO ceps (cep, logradouro, bairro, id_cidade) VALUES
('13010-111', 'Av. Francisco Glicério', 'Centro', 1),
('13025-002', 'Rua Coronel Quirino', 'Cambuí', 1),
('14020-260', 'Av. Professor João Fiúsa', 'Jardim Irajá', 2);


-- TUTORES, E-MAILS E TELEFONES

INSERT INTO tutores (id_tutor, nome, cpf, cep, numero, complemento) VALUES
(1, 'Fernanda Mendes', '412.589.630-11', '13010-111', '840', 'Apto 51'),
(2, 'Ricardo Mendes', '523.690.741-22', '13010-111', '840', 'Apto 51'),
(3, 'Juliana Costa', '634.701.852-33', '13025-002', '215', 'Casa 2');

INSERT INTO tutores_emails (id_tutor, email) VALUES
(1, 'fernanda.mendes@vetmail.com'),
(1, 'fernanda.comercial@vetmail.com'),
(2, 'ricardo.mendes@vetmail.com'),
(3, 'juliana.costa@vetmail.com');

INSERT INTO tutores_telefones (id_tutor, telefone, tipo) VALUES
(1, '(19) 99123-4567', 'WHATSAPP'),
(1, '(19) 3231-8899', 'RESIDENCIAL'),
(2, '(19) 98234-5678', 'CELULAR'),
(3, '(19) 97345-6789', 'WHATSAPP');


-- TERMOS DE CONSENTIMENTO

INSERT INTO termos_consentimento (id_tutor, tipo_termo, hash_assinatura, termo_aceito, ip_assinatura) VALUES
(1, 'CIRURGIA', 'hash_fernanda_cirurgia_2026', TRUE, '189.44.12.80'),
(2, 'GERAL', NULL, TRUE, 'Presencial'),
(3, 'ANESTESIA', 'hash_juliana_anestesia_2026', TRUE, '201.18.90.45');


-- PETS, VÍNCULOS, ALERGIAS E CONDIÇÕES MÉDICAS

INSERT INTO pets (id_pet, nome, data_nascimento, especie, raca, sexo, peso, cor, castrado) VALUES
(1, 'Thor', '2021-03-18', 'Canino', 'Golden Retriever', 'M', 32.50, 'Dourado', TRUE),
(2, 'Luna', '2023-07-10', 'Felino', 'Siamês', 'F', 4.20, 'Creme e Marrom', TRUE),
(3, 'Paçoca', '2020-11-05', 'Canino', 'SRD', 'M', 11.80, 'Caramelo', FALSE);

INSERT INTO tutores_pets (id_tutor, id_pet, parentesco, is_principal) VALUES
(1, 1, 'Proprietária', TRUE),
(2, 1, 'Cônjuge', FALSE),
(1, 2, 'Proprietária', TRUE),
(2, 2, 'Cônjuge', FALSE),
(3, 3, 'Proprietária', TRUE),
(1, 3, 'Cuidadora', FALSE);

INSERT INTO alergias (id_alergia, descricao) VALUES
(1, 'Proteína de Frango'),
(2, 'Dipirona'),
(3, 'Picada de Pulga (DAPP)'),
(4, 'Pólen Sazonal');

INSERT INTO pets_alergias (id_pet, id_alergia, observacao, gravidade) VALUES
(1, 1, 'Apresenta dermatite e prurido intenso', 'MODERADA'),
(1, 3, 'Manter antipulgas rigorosamente em dia', 'ALTA'),
(2, 2, 'Reação adversa severa em sedação anterior', 'ALTA');

INSERT INTO condicoes_medicas (id_condicao, descricao) VALUES
(1, 'Displasia Coxofemoral'),
(2, 'Insuficiência Renal Crônica'),
(3, 'Sopro Cardíaco Grau II');

INSERT INTO pets_condicoes (id_pet, id_condicao, diagnostico, data_registro) VALUES
(1, 1, 'Displasia leve em membro posterior direito; fisioterapia preventiva', '2025-08-14');


-- VETERINÁRIOS

INSERT INTO veterinarios (id_veterinario, nome, crmv, especialidade, telefone, email) VALUES
(1, 'Dr. Henrique Almeida', 'CRMV-SP 41892', 'Clínica Geral e Cirurgia', '(19) 99456-1122', 'henrique.almeida@vetcare.com.br'),
(2, 'Dra. Beatriz Nogueira', 'CRMV-SP 52710', 'Medicina Felina', '(19) 99567-3344', 'beatriz.nogueira@vetcare.com.br');


-- CONSULTAS E ATENDIMENTOS (CHECK-IN / CHECK-OUT)

INSERT INTO consultas_atendimentos (
    id_pet, id_veterinario, id_tutor_responsavel,
    data_hora_entrada, data_hora_saida, status,
    triagem_urgencia, peso_atual, motivo
) VALUES
(1, 1, 1, '2026-12-20 09:00:00', NULL, 'EM_ATENDIMENTO', 'MODERADA', 32.80, 'Claudicação leve após passeio no parque'),
(2, 2, 2, '2026-12-20 09:30:00', '2026-12-20 10:45:00', 'FINALIZADO', 'BAIXA', 4.25, 'Consulta de rotina e avaliação odontológica'),
(3, 1, 3, '2026-12-21 14:00:00', NULL, 'AGENDADO', 'BAIXA', 11.90, 'Avaliação pré-operatória para castração');


-- Cenário 1 — Evolução Clínica, Alertas de Prontuário e Alta Ambulatorial


-- 1) Registrar alta clínica do atendimento de Thor com conduta ortopédica e horário de check-out
UPDATE consultas_atendimentos
SET status = 'FINALIZADO',
    data_hora_saida = '2026-12-20 10:20:00',
    triagem_urgencia = 'BAIXA',
    peso_atual = 32.90,
    motivo = 'Claudicação avaliada sem fratura; prescrito anti-inflamatório por 5 dias e retorno fisioterápico.'
WHERE id_atendimento = 1;

-- 2) Sincronizar o peso atualizado de Thor no prontuário principal (dispara data_ultima_atualizacao)
UPDATE pets
SET peso = 32.90
WHERE id_pet = 1;

-- 3) Atualizar diagnóstico evolutivo da displasia coxofemoral de Thor após exame físico
UPDATE pets_condicoes
SET diagnostico = 'Displasia grau leve estável; liberado para hidroterapia semanal.',
    data_registro = '2026-12-20'
WHERE id_pet = 1 AND id_condicao = 1;

-- 4) Elevar gravidade da alergia medicamentosa de Luna para alerta crítico pré-anestésico
UPDATE pets_alergias
SET gravidade = 'CRITICA',
    observacao = 'PROIBIDO administrar dipirona; risco de choque anafilático em procedimentos futuros.'
WHERE id_pet = 2 AND id_alergia = 2;

-- 5) Atualizar peso de Luna após consulta de rotina felina
UPDATE pets
SET peso = 4.25
WHERE id_pet = 2;

-- 6) Registrar desligamento/afastamento temporário de veterinário preservando o histórico clínico
UPDATE veterinarios
SET ativo = FALSE
WHERE id_veterinario = 2;


-- Cenário 2 — Cancelamento de Consulta e Higienização de Catálogos Clínicos


-- 1) Cancelar e remover agendamento futuro de Paçoca antes do check-in na recepção
DELETE FROM consultas_atendimentos
WHERE id_atendimento = 3
  AND status = 'AGENDADO';

-- 2) Remover e-mail comercial secundário desativado da tutora Fernanda para evitar falhas no envio de receitas
DELETE FROM tutores_emails
WHERE id_tutor = 1
  AND email = 'fernanda.comercial@vetmail.com';

-- 3) Remover alergia de catálogo sem pacientes vinculados (higienização de cadastros duplicados/ociosos)
DELETE FROM alergias
WHERE id_alergia = 4;

-- 4) Remover condições médicas de catálogo sem histórico clínico associado
DELETE FROM condicoes_medicas
WHERE id_condicao IN (2, 3);
