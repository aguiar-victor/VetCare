Sistema VetCare

VetCare é um sistema projetado para otimizar o acolhimento, o prontuário clínico, o controle de consultas e a segurança de animais de estimação em clínicas e hospitais veterinários, utilizando um banco de dados relacional normalizado (vetcareDB) para garantir integridade cadastral e agilidade no atendimento de emergências.

Minimundo:

Em clínicas veterinárias de médio e grande porte, o atendimento na recepção e na triagem costuma enfrentar lentidão devido à dificuldade de validar vínculos entre tutores e animais, consultar o histórico de condições médicas crônicas e localizar termos de consentimento para procedimentos. O processo manual ou desintegrado gera filas, duplicidade de prontuários, perda de histórico clínico e aumenta o risco de erros críticos em situações de emergência (como administração de medicamentos a animais alérgicos).

Solução Proposta

Uma plataforma centralizada que:

01 Unifica Tutores e Pets (Relacionamento N:N): Um tutor pode ser responsável por vários animais, e um pet pode possuir múltiplos tutores autorizados (ex.: proprietário, cônjuge, familiares, cuidador), com indicação clara do parentesco e de quem é o tutor principal.

02 Digitalização de Termos de Consentimento com Rastreabilidade: Registro do aceite de termos clínicos e cirúrgicos (CIRURGIA, ANESTESIA, INTERNACAO, GERAL), com hash de assinatura, data/hora e IP de origem vinculados ao cadastro do tutor.

03 Acesso Rápido a Informações Clínicas Estruturadas: Alergias medicamentosas/alimentares (com classificação de gravidade) e condições médicas crônicas (com diagnóstico e data de registro) catalogadas de forma padronizada, permitindo alertas imediatos na tela do veterinário.

04 Controle de Consultas, Triagem e Trilha de Auditoria: Registro de check-in/check-out na clínica em tempo real, com classificação de triagem de urgência, aferição do peso atual, motivo do atendimento, veterinário responsável, tutor responsável pelo atendimento, status do fluxo clínico (AGENDADO, EM_ATENDIMENTO, FINALIZADO) e histórico de atualizações cadastrais.

05 Estrutura do Banco de Dados e Mudanças Relacionais
Em relação ao modelo inicial, a arquitetura foi evoluída para 15 tabelas para eliminar redundâncias e suportar cenários reais de produção:

Entidades Principais

Endereçamento (estados, cidades, ceps): Decomposição hierárquica do endereço para evitar repetição de nomes de estados (id_estado como PK e uf com restrição UNIQUE), cidades (vinculadas a id_estado), bairros e logradouros.

Tutores: Armazena os dados únicos dos adultos responsáveis pelos animais (cpf com restrição UNIQUE), vinculando-se ao endereço via cep, além de numero, complemento e criado_em.

Contatos Multivalorados (tutores_emails, tutores_telefones): Permitem que cada tutor cadastre múltiplos e-mails e telefones categorizados (CELULAR, RESIDENCIAL, COMERCIAL, WHATSAPP).

Termos_consentimento: Registra o aceite dos termos de responsabilidade clínica e cirúrgica, armazenando tipo_termo (CIRURGIA, ANESTESIA, INTERNACAO, GERAL), hash_assinatura, termo_aceito, data_assinatura e ip_assinatura.

Pets: Cadastra os animais com dados vitais (nome, data_nascimento, especie, raca, sexo, peso, cor, castrado), além das colunas evolutivas da Etapa 1: ativo (para inativação lógica sem perda de histórico) e data_ultima_atualizacao (auditoria automática).

Tutores_pets (Mudança de 1:N para N:N): Substitui a antiga chave estrangeira direta em pets, permitindo múltiplos tutores autorizados por animal e armazenando atributos próprios do vínculo (parentesco e is_principal).

Catálogos Clínicos (alergias, condicoes_medicas) e Tabelas Associativas (pets_alergias, pets_condicoes): Substituem campos de texto livre por relacionamentos N:N padronizados, permitindo buscas exatas em emergências, controle de gravidade/observações nas alergias e acompanhamento de diagnóstico/data de registro nas condições médicas.

Veterinarios: Gerencia o corpo clínico da instituição (nome, especialidade, telefone, email), evoluído na Etapa 1 com crmv (obrigatório e com restrição UNIQUE) e ativo (controle lógico para preservar o histórico de atendimentos).

Consultas_atendimentos: Controla o fluxo clínico (data_hora_entrada e data_hora_saida), status (AGENDADO, EM_ATENDIMENTO, FINALIZADO), triagem_urgencia, peso_atual e motivo, vinculando o pet, o veterinário responsável e o tutor responsável pelo atendimento.

Aplicação das Formas Normais (1FN, 2FN e 3FN) no Código

Primeira Forma Normal (1FN) — Atomicidade e Fim de Grupos Repetitivos

A 1FN determina que cada coluna deve conter apenas um valor atômico (indivisível) e não devem existir atributos multivalorados ou listas separadas por vírgula.

Onde é aplicada no script-ddl.sql:

E-mails e Telefones: Em vez de uma coluna telefones ou emails com vários valores em tutores, foram criadas as tabelas filhas tutores_emails e tutores_telefones com chave estrangeira id_tutor.

Alergias e Condições Médicas: Em vez de listar "Dipirona, Frango" ou "Displasia, Sopro Cardíaco" em um único campo de pets, foram criadas as tabelas de catálogo alergias e condicoes_medicas junto às tabelas associativas pets_alergias e pets_condicoes.

Segunda Forma Normal (2FN) — Eliminação de Dependências Parciais

A 2FN exige que todos os atributos não-chave dependam da totalidade da chave primária (especialmente relevante em tabelas com chave primária composta).

Onde é aplicada no script-ddl.sql:

tutores_pets (PRIMARY KEY (id_tutor, id_pet)): Os atributos parentesco e is_principal dependem do par completo (da relação específica entre aquele tutor e aquele animal — ex.: Fernanda é Proprietária de Thor e Cuidadora de Paçoca), e não apenas de id_tutor ou apenas de id_pet.

pets_alergias (PRIMARY KEY (id_pet, id_alergia)) e pets_condicoes (PRIMARY KEY (id_pet, id_condicao)): Os atributos observacao e gravidade (em alergias) e diagnostico e data_registro (em condições médicas) dependem exclusivamente da combinação daquele pet com aquela alergia ou condição específica, enquanto a descrição geral fica isolada nas tabelas de catálogo.

Terceira Forma Normal (3FN) — Eliminação de Dependências Transitivas

A 3FN determina que nenhum atributo não-chave deve depender de outro atributo não-chave (todo atributo deve depender direta e exclusivamente da chave primária).

Onde é aplicada no script-ddl.sql:

Hierarquia de Endereço (tutores -> ceps -> cidades -> estados): Se logradouro, bairro, nome_cidade, nome_estado e uf estivessem dentro de tutores, eles dependeriam transitivamente de cep (e não de id_tutor). Ao separar em três tabelas (ceps guarda logradouro, bairro e id_cidade; cidades guarda nome_cidade e id_estado; estados guarda nome_estado e uf), cada atributo depende diretamente da sua respectiva PK.

Isolamento de parentesco: Movido para tutores_pets porque o vínculo não é uma característica fixa do tutor nem do pet isoladamente, evitando dependências transitivas.

Modelo Entidade-Relacionamento (MER)

5.1. Representação Textual (DER Conceitual)

ESTADO (1,1) ------ (0,n) CIDADE
Um estado possui várias cidades; cada cidade pertence a um único estado.

CIDADE (1,1) ------ (0,n) CEP
Uma cidade possui vários CEPs; cada CEP pertence a uma única cidade.

CEP (0,n) ------ (1,1) TUTOR
Um CEP localiza vários tutores; cada tutor possui um CEP de endereço (opcional).

TUTOR (1,1) ------ (0,n) TUTOR_EMAIL / TUTOR_TELEFONE
Um tutor pode ter vários e-mails e vários telefones cadastrados.

TUTOR (1,1) ------ (0,n) TERMO_CONSENTIMENTO
Um tutor pode possuir um ou mais termos de consentimento aceitos ao longo do tempo.

TUTOR (1,1) ------ (1,n) TUTORES_PETS (1,n) ------ (1,1) PET
Relacionamento N:N resolvido pela tabela associativa tutores_pets: um tutor pode ter vários pets e um pet pode ter vários tutores autorizados.

PET (1,1) ------ (0,n) PETS_ALERGIAS (1,n) ------ (1,1) ALERGIA
Um pet pode apresentar nenhuma ou várias alergias catalogadas.

PET (1,1) ------ (0,n) PETS_CONDICOES (1,n) ------ (1,1) CONDICAO_MEDICA
Um pet pode possuir nenhuma ou várias condições médicas registradas.

VETERINARIO (1,1) ------ (0,n) CONSULTA_ATENDIMENTO
Um veterinário realiza nenhum ou vários atendimentos clínicos.

PET (1,1) ------ (0,n) CONSULTA_ATENDIMENTO
Um pet pode ter múltiplos registros de entrada e saída em consultas e atendimentos.

TUTOR (Responsável) (1,1) ------ (0,n) CONSULTA_ATENDIMENTO
Todo registro de atendimento exige um tutor responsável vinculado à consulta.


Gráfico do Diagrama Entidade-Relacionamento


<img width="1344" height="756" alt="Diagrama ER" src="https://github.com/user-attachments/assets/d3317fdb-5c15-4c22-bf2c-4980df10cfc0" />


Gráfico do Diagrama ER - Modelo Lógico.

<img width="1344" height="756" alt="Diagrama ER modelo logico" src="https://github.com/user-attachments/assets/fd96638d-4573-4d8b-b6ef-a8e3ede0ab12" />

