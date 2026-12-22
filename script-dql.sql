USE vetcareDB;


-- CONSULTAS INICIAIS DO SISTEMA (OPERAÇÃO E EMERGÊNCIA)


-- Consulta 1: Pets em atendimento ou agendados com tutor principal, alergias e condições médicas

SELECT
    ca.id_atendimento AS atendimento,
    ca.triagem_urgencia AS urgencia,
    p.nome AS pet,
    p.especie,
    TIMESTAMPDIFF(YEAR, p.data_nascimento, CURDATE()) AS idade_anos,
    v.nome AS veterinario,
    t.nome AS tutor_principal,
    tp.parentesco,
    GROUP_CONCAT(DISTINCT tt.telefone SEPARATOR ' | ') AS telefones,
    COALESCE(GROUP_CONCAT(DISTINCT a.descricao SEPARATOR ', '), 'Nenhuma') AS alergias,
    COALESCE(GROUP_CONCAT(DISTINCT cm.descricao SEPARATOR ', '), 'Nenhuma') AS condicoes_medicas,
    ca.data_hora_entrada AS entrada
FROM consultas_atendimentos ca
INNER JOIN veterinarios v ON ca.id_veterinario = v.id_veterinario
INNER JOIN pets p ON ca.id_pet = p.id_pet
INNER JOIN tutores_pets tp ON p.id_pet = tp.id_pet AND tp.is_principal = TRUE
INNER JOIN tutores t ON tp.id_tutor = t.id_tutor
LEFT JOIN tutores_telefones tt ON t.id_tutor = tt.id_tutor
LEFT JOIN pets_alergias pa ON p.id_pet = pa.id_pet
LEFT JOIN alergias a ON pa.id_alergia = a.id_alergia
LEFT JOIN pets_condicoes pc ON p.id_pet = pc.id_pet
LEFT JOIN condicoes_medicas cm ON pc.id_condicao = cm.id_condicao
WHERE ca.status IN ('EM_ATENDIMENTO', 'AGENDADO')
GROUP BY
    ca.id_atendimento, ca.triagem_urgencia, p.nome, p.especie, p.data_nascimento,
    v.nome, t.nome, tp.parentesco, ca.data_hora_entrada
ORDER BY ca.data_hora_entrada ASC;

-- Consulta 2: Tutores autorizados para retirada dos pets em atendimento ou agendados

SELECT
    ca.id_atendimento AS atendimento,
    p.nome AS pet,
    t_ent.nome AS quem_fez_checkin,
    t_aut.nome AS tutor_autorizado,
    tp.parentesco,
    GROUP_CONCAT(DISTINCT CONCAT(tt.tipo, ': ', tt.telefone) SEPARATOR ' | ') AS contatos,
    GROUP_CONCAT(DISTINCT te.email SEPARATOR ' | ') AS emails
FROM consultas_atendimentos ca
INNER JOIN pets p ON ca.id_pet = p.id_pet
INNER JOIN tutores t_ent ON ca.id_tutor_responsavel = t_ent.id_tutor
INNER JOIN tutores_pets tp ON p.id_pet = tp.id_pet
INNER JOIN tutores t_aut ON tp.id_tutor = t_aut.id_tutor
LEFT JOIN tutores_telefones tt ON t_aut.id_tutor = tt.id_tutor
LEFT JOIN tutores_emails te ON t_aut.id_tutor = te.id_tutor
WHERE ca.status IN ('EM_ATENDIMENTO', 'AGENDADO')
  AND ca.id_veterinario = 1
GROUP BY
    ca.id_atendimento, p.nome, t_ent.nome,
    t_aut.nome, tp.parentesco, tp.is_principal
ORDER BY p.nome, tp.is_principal DESC;


-- Consulta 3: Alerta rápido de alergias para pets ativos na clínica

SELECT
    p.id_pet,
    p.nome AS pet,
    p.especie,
    p.peso,
    a.descricao AS alergia,
    pa.gravidade,
    pa.observacao AS detalhe_alergia,
    t.nome AS tutor_principal,
    tt.telefone AS whatsapp_contato
FROM pets p
INNER JOIN pets_alergias pa ON p.id_pet = pa.id_pet
INNER JOIN alergias a ON pa.id_alergia = a.id_alergia
INNER JOIN tutores_pets tp ON p.id_pet = tp.id_pet AND tp.is_principal = TRUE
INNER JOIN tutores t ON tp.id_tutor = t.id_tutor
LEFT JOIN tutores_telefones tt ON t.id_tutor = tt.id_tutor AND tt.tipo = 'WHATSAPP'
WHERE p.ativo = TRUE
ORDER BY p.nome, pa.gravidade DESC, a.descricao;


-- INVESTIGAÇÃO PARA SANEAMENTO (UPDATES — CENÁRIO 1)


-- 1) Localizar atendimento de Thor em andamento para registrar alta ambulatorial e check-out

SELECT id_atendimento, id_pet, id_veterinario, status, triagem_urgencia, peso_atual, data_hora_saida, motivo
FROM consultas_atendimentos
WHERE status = 'EM_ATENDIMENTO' AND id_pet = 1;

-- Resultado encontrado:
-- id_atendimento=1 | id_pet=1 | id_veterinario=1 | status='EM_ATENDIMENTO' | triagem_urgencia='MODERADA' | peso_atual=32.80 | data_hora_saida=NULL | motivo='Claudicação leve após passeio no parque'

-- 2 e 5) Localizar prontuários de Thor e Luna para sincronização de peso após atendimento

SELECT id_pet, nome, especie, raca, peso, ativo
FROM pets
WHERE id_pet IN (1, 2);

-- Resultado encontrado:
-- id_pet=1 | nome='Thor' | especie='Canino' | raca='Golden Retriever' | peso=32.50 | ativo=1
-- id_pet=2 | nome='Luna' | especie='Felino' | raca='Siamês'           | peso=4.20  | ativo=1

-- 3) Localizar condição médica de Thor para atualização de diagnóstico evolutivo

SELECT pc.id_pet, p.nome AS pet, cm.descricao AS condicao, pc.diagnostico, pc.data_registro
FROM pets_condicoes pc
INNER JOIN pets p ON pc.id_pet = p.id_pet
INNER JOIN condicoes_medicas cm ON pc.id_condicao = cm.id_condicao
WHERE pc.id_pet = 1 AND pc.id_condicao = 1;

-- Resultado encontrado:
-- id_pet=1 | pet='Thor' | condicao='Displasia Coxofemoral' | diagnostico='Displasia leve em membro posterior direito; fisioterapia preventiva' | data_registro='2025-08-14'

-- 4) Localizar alergia medicamentosa de Luna para elevação de gravidade para alerta crítico

SELECT pa.id_pet, p.nome AS pet, a.descricao AS alergia, pa.gravidade, pa.observacao
FROM pets_alergias pa
INNER JOIN pets p ON pa.id_pet = p.id_pet
INNER JOIN alergias a ON pa.id_alergia = a.id_alergia
WHERE pa.id_pet = 2 AND pa.id_alergia = 2;

-- Resultado encontrado:
-- id_pet=2 | pet='Luna' | alergia='Dipirona' | gravidade='ALTA' | observacao='Reação adversa severa em sedação anterior'

-- 6) Localizar veterinário ativo para registro de afastamento/inativação lógica

SELECT id_veterinario, nome, crmv, especialidade, ativo
FROM veterinarios
WHERE id_veterinario = 2;

-- Resultado encontrado:
-- id_veterinario=2 | nome='Dra. Beatriz Nogueira' | crmv='CRMV-SP 52710' | especialidade='Medicina Felina' | ativo=1


-- INVESTIGAÇÃO PARA EXPURGO (DELETES — CENÁRIO 2)


-- Registro 1: Agendamento futuro de Paçoca antes do check-in (status AGENDADO)
SELECT id_atendimento, id_pet, id_veterinario, data_hora_entrada, status, motivo
FROM consultas_atendimentos
WHERE id_atendimento = 3 AND status = 'AGENDADO';

-- Resultado encontrado:
-- id_atendimento=3 | id_pet=3 | id_veterinario=1 | data_hora_entrada='2026-12-21 14:00:00' | status='AGENDADO' | motivo='Avaliação pré-operatória para castração'
-- Ordem de exclusão: Sem dependências em tabela filha. Pode excluir direto de consultas_atendimentos.

-- Registro 2: E-mail comercial secundário desativado da tutora Fernanda
SELECT id_email, id_tutor, email
FROM tutores_emails
WHERE id_tutor = 1 AND email = 'fernanda.comercial@vetmail.com';

-- Resultado encontrado:
-- id_email=2 | id_tutor=1 | email='fernanda.comercial@vetmail.com'
-- Ordem de exclusão: Sem dependências em tabela filha. Pode excluir direto de tutores_emails.

-- Registro 3: Alergia de catálogo ('Pólen Sazonal') sem uso em pets_alergias

SELECT a.id_alergia, a.descricao, COUNT(pa.id_pet) AS total_vinculos
FROM alergias a
LEFT JOIN pets_alergias pa ON a.id_alergia = pa.id_alergia
WHERE a.descricao = 'Pólen Sazonal'
GROUP BY a.id_alergia, a.descricao;

-- Resultado encontrado:
-- id_alergia=4 | descricao='Pólen Sazonal' | total_vinculos=0
-- Ordem de exclusão: Sem dependências em tabela filha. Pode excluir direto de alergias.

-- Registro 4: Condições médicas cadastradas no catálogo sem nenhum pet vinculado

SELECT cm.id_condicao, cm.descricao, COUNT(pc.id_pet) AS total_vinculos
FROM condicoes_medicas cm
LEFT JOIN pets_condicoes pc ON cm.id_condicao = pc.id_condicao
GROUP BY cm.id_condicao, cm.descricao
HAVING total_vinculos = 0;

-- Resultado encontrado:
-- id_condicao=2 | descricao='Insuficiência Renal Crônica' | total_vinculos=0
-- id_condicao=3 | descricao='Sopro Cardíaco Grau II'      | total_vinculos=0
-- Ordem de exclusão: Sem dependências em tabela filha. Podem ser excluídas direto de condicoes_medicas.


-- ETAPA 3: RELATÓRIOS GERENCIAIS E ANÁLISES CRUZADAS


-- 3.1. Relatório de Cruzamento Completo (INNER JOIN + ORDER BY)
-- Pergunta de negócio: Qual o histórico consolidado de atendimentos clínicos na
-- VetCare, exibindo o veterinário, a data/hora de entrada, o pet, o tutor
-- responsável pelo check-in, a triagem e o status, ordenado da entrada mais
-- recente para a mais antiga e pelo nome do pet?

SELECT
    v.nome AS veterinario,
    ca.data_hora_entrada,
    p.nome AS pet,
    p.especie,
    t.nome AS tutor_responsavel,
    ca.triagem_urgencia,
    ca.status
FROM consultas_atendimentos ca
INNER JOIN veterinarios v ON ca.id_veterinario = v.id_veterinario
INNER JOIN pets p ON ca.id_pet = p.id_pet
INNER JOIN tutores t ON ca.id_tutor_responsavel = t.id_tutor
ORDER BY ca.data_hora_entrada DESC, p.nome ASC;

-- Resultado tabular (após Cenários 1 e 2):
-- Dra. Beatriz Nogueira | 2026-12-20 09:30:00 | Luna | Felino | Ricardo Mendes  | BAIXA | FINALIZADO
-- Dr. Henrique Almeida  | 2026-12-20 09:00:00 | Thor | Canino | Fernanda Mendes | BAIXA | FINALIZADO

-- 3.2. Relatório de Ociosidade ou Pendências (LEFT JOIN + WHERE ... IS NULL)
-- Pergunta de negócio: Quais pets ativos cadastrados ainda não possuem nenhum
-- atendimento registrado no histórico clínico da VetCare?

SELECT
    p.id_pet,
    p.nome AS pet,
    p.especie,
    p.raca,
    p.peso,
    t.nome AS tutor_principal
FROM pets p
INNER JOIN tutores_pets tp ON p.id_pet = tp.id_pet AND tp.is_principal = TRUE
INNER JOIN tutores t ON tp.id_tutor = t.id_tutor
LEFT JOIN consultas_atendimentos ca ON p.id_pet = ca.id_pet
WHERE p.ativo = TRUE
  AND ca.id_atendimento IS NULL
ORDER BY p.nome ASC;

-- Resultado tabular (após Cenários 1 e 2):
-- id_pet=3 | Paçoca | Canino | SRD | 11.80 | Juliana Costa

-- 3.3. Relatório de Indicadores e Agrupamento (INNER JOIN + GROUP BY + 2+ Agregações)
-- Pergunta de negócio: Quantos atendimentos foram realizados por veterinário,
-- quantos pets distintos foram atendidos, qual a média de peso aferido e qual
-- foi a primeira e última entrada registrada?

SELECT
    v.nome AS veterinario,
    v.crmv,
    v.ativo,
    COUNT(ca.id_atendimento) AS total_atendimentos,
    COUNT(DISTINCT p.id_pet) AS total_pets_unicos,
    ROUND(AVG(ca.peso_atual), 2) AS media_peso_aferido,
    MIN(ca.data_hora_entrada) AS primeira_entrada,
    MAX(ca.data_hora_entrada) AS ultima_entrada
FROM veterinarios v
INNER JOIN consultas_atendimentos ca ON v.id_veterinario = ca.id_veterinario
INNER JOIN pets p ON ca.id_pet = p.id_pet
GROUP BY v.id_veterinario, v.nome, v.crmv, v.ativo
ORDER BY total_atendimentos DESC, v.nome ASC;

-- Resultado tabular (após Cenários 1 e 2):
-- Dr. Henrique Almeida  | CRMV-SP 41892 | 1 | 1 | 1 | 32.90 | 2026-12-20 09:00:00 | 2026-12-20 09:00:00
-- Dra. Beatriz Nogueira | CRMV-SP 52710 | 0 | 1 | 1 |  4.25 | 2026-12-20 09:30:00 | 2026-12-20 09:30:00
