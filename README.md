Sistema VetCare 

VetCare é um sistema projetado para otimizar o acolhimento, o prontuário clínico, o controle de internação e a segurança de animais de estimação em clínicas e hospitais veterinários, utilizando um banco de dados relacional normalizado (vetcareDB) para garantir integridade cadastral e agilidade no atendimento de emergências.

Minimundo :

Em clínicas veterinárias de médio e grande porte, o atendimento na recepção e na triagem costuma enfrentar lentidão devido à dificuldade de validar vínculos entre tutores e animais, conferir carteiras de vacinação físicas e localizar termos de consentimento para procedimentos. O processo manual ou desintegrado gera filas, duplicidade de prontuários, perda de histórico clínico e aumenta o risco de erros críticos em situações de emergência (como administração de medicamentos a animais alérgicos).

Solução Proposta

Uma plataforma centralizada que:

01 Unifica Tutores e Pets (Relacionamento N:N): Um tutor pode ser responsável por vários animais, e um pet pode possuir múltiplos tutores autorizados (ex.: casal, familiares, cuidador), com indicação clara de quem é o tutor principal.

02 Digitalização de Termos de Consentimento com Rastreabilidade: Registro do aceite de termos para cirurgias, anestesias e internações (digital ou físico), com hash de assinatura, data/hora e IP de origem vinculados ao cadastro do tutor.

03 Acesso Rápido a Informações Clínicas Estruturadas: Alergias medicamentosas/alimentares e histórico vacinal catalogados de forma padronizada, permitindo alertas imediatos na tela do veterinário.

04 Controle de Atendimentos, Internação e Trilha de Auditoria: Registro de check-in/check-out na clínica em tempo real, com rastreabilidade de quem entregou e quem retirou o animal, veterinário responsável, status do atendimento e histórico de atualizações cadastrais.

05 Estrutura do Banco de Dados e Mudanças Relacionais
Em relação ao modelo inicial, a arquitetura foi evoluída para 15 tabelas para eliminar redundâncias e suportar cenários reais de produção:

Entidades Principais

Endereçamento (estados, cidades, ceps): Decomposição hierárquica do endereço para evitar repetição de nomes de cidades, estados, bairros e logradouros.

Tutores: Armazena os dados únicos dos adultos responsáveis pelos animais (cpf com restrição UNIQUE), vinculando-se ao endereço via cep.

Contatos Multivalorados (tutores_emails, tutores_telefones): Permitem que cada tutor cadastre múltiplos e-mails e telefones categorizados (CELULAR, RESIDENCIAL, COMERCIAL, WHATSAPP).

Termos_consentimento: Registra o aceite dos termos de responsabilidade clínica e cirúrgica, tipo de assinatura (DIGITAL ou FISICA), hash digital e ip_assinatura.

Pets: Cadastra os animais com dados vitais (especie, raca, tipo_sanguineo, microchip, observacoes_clinicas), além das colunas evolutivas ativo (para inativação lógica sem perda de histórico) e data_ultima_atualizacao (auditoria automática).

Pets_tutores (Mudança de 1:N para N:N): Substitui a antiga chave estrangeira direta em pets, permitindo múltiplos tutores autorizados por animal e armazenando atributos próprios do vínculo (tipo_vinculo e is_principal).

Catálogos Clínicos (alergias, vacinas) e Tabelas Associativas (pets_alergias, pets_vacinas): Substituem campos de texto livre por relacionamentos N:N padronizados, permitindo buscas exatas em emergências e controle de doses/lotes vacinais.

Veterinarios: Gerencia o corpo clínico da instituição, contendo crmv (com restrição UNIQUE), especialidade, status_profissional (ATIVO, FERIAS, INATIVO) e carga horária.

Atendimentos: Tabela associativa que controla o fluxo clínico (check-in/check-out), código da pulseira/coleira de identificação, status (AGUARDANDO, EM_ATENDIMENTO, INTERNADO, ALTA, CANCELADO), observações de triagem, o veterinário responsável e os tutores responsáveis pela entrada e pela retirada do pet.

Aplicação das Formas Normais (1FN, 2FN e 3FN) no Código

Primeira Forma Normal (1FN) — Atomicidade e Fim de Grupos Repetitivos

A 1FN determina que cada coluna deve conter apenas um valor atômico (indivisível) e não devem existir atributos multivalorados ou listas separadas por vírgula.

Onde é aplicada no script-ddl.sql:

E-mails e Telefones: Em vez de uma coluna telefones ou emails com vários valores em tutores, foram criadas as tabelas filhas tutores_emails e tutores_telefones com chave estrangeira id_tutor.

Alergias e Vacinas: Em vez de listar "Dipirona, Frango" ou "V10, Antirrábica" em um único campo de pets, foram criadas as tabelas de catálogo alergias e vacinas junto às tabelas associativas pets_alergias e pets_vacinas.

Segunda Forma Normal (2FN) — Eliminação de Dependências Parciais

A 2FN exige que todos os atributos não-chave dependam da totalidade da chave primária (especialmente relevante em tabelas com chave primária composta).

Onde é aplicada no script-ddl.sql:

pets_tutores (PRIMARY KEY (id_pet, id_tutor)): Os atributos tipo_vinculo e is_principal dependem do par completo (da relação específica entre aquele animal e aquele tutor — ex.: Carlos é Proprietário de Thor e Cuidador de Luna), e não apenas de id_pet ou apenas de id_tutor.

pets_alergias (PRIMARY KEY (id_pet, id_alergia)) e pets_vacinas (PRIMARY KEY (id_pet, id_vacina, data_aplicacao)): Os atributos observacao (em alergias) e lote / proxima_dose (em vacinas) dependem exclusivamente da combinação daquele pet com aquela condição/vacina específica, enquanto a descrição geral fica isolada nas tabelas de catálogo.

Terceira Forma Normal (3FN) — Eliminação de Dependências Transitivas

A 3FN determina que nenhum atributo não-chave deve depender de outro atributo não-chave (todo atributo deve depender direta e exclusivamente da chave primária).

Onde é aplicada no script-ddl.sql:

Hierarquia de Endereço (tutores → ceps → cidades → estados): Se logradouro, bairro, nome_cidade e nome_estado estivessem dentro de tutores, eles dependeriam transitivamente de cep (e não de id_tutor). Ao separar em três tabelas (ceps guarda logradouro, bairro e id_cidade; cidades guarda nome_cidade e uf; estados guarda nome_estado), cada atributo depende diretamente da sua respectiva PK.

Isolamento de tipo_vinculo: Movido para pets_tutores porque o vínculo não é uma característica fixa do tutor nem do pet isoladamente, evitando dependências transitivas.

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

TUTOR (1,1) ------ (1,n) PETS_TUTORES (1,n) ------ (1,1) PET
Relacionamento N:N resolvido pela tabela associativa pets_tutores: um tutor pode ter vários pets e um pet pode ter vários tutores autorizados.

PET (1,1) ------ (0,n) PETS_ALERGIAS (1,n) ------ (1,1) ALERGIA
Um pet pode apresentar nenhuma ou várias alergias catalogadas.

PET (1,1) ------ (0,n) PETS_VACINAS (1,n) ------ (1,1) VACINA
Um pet pode possuir nenhum ou vários registros de vacinas aplicadas.

VETERINARIO (1,1) ------ (0,n) ATENDIMENTO
Um veterinário realiza nenhum ou vários atendimentos clínicos.

PET (1,1) ------ (0,n) ATENDIMENTO
Um pet pode ter múltiplos registros de entrada/saída em atendimentos.

TUTOR (Entrada) (1,1) ------ (0,n) ATENDIMENTO
Todo registro de atendimento exige um tutor que realizou o check-in do animal.

TUTOR (Saída) (0,1) ------ (0,n) ATENDIMENTO
O tutor responsável pela retirada é opcional enquanto o pet ainda estiver com status EM_ATENDIMENTO ou INTERNADO.


Gráfico do Diagrama Entidade-Relacionamento


<img width="1344" height="756" alt="Diagrama ER" src="https://github.com/user-attachments/assets/d3317fdb-5c15-4c22-bf2c-4980df10cfc0" />


Gráfico do Diagrama ER - Modelo Lógico.


<img width="1344" height="756" alt="Diagrama ER modelo logico" src="https://github.com/user-attachments/assets/fd96638d-4573-4d8b-b6ef-a8e3ede0ab12" />

