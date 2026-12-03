# Plataforma de Gestão de Saúde — Clínica Vida+

## Documentação Técnica

Sistema integrado de gestão clínica, controle de acesso e atendimento ambulatorial desenvolvido para solucionar os gargalos operacionais da **Clínica Vida+** (modelo de atendimento particular e convênios), atendendo às demandas da diretoria administrativa (**Sra. Helena**), corpo clínico, recepção e pacientes.

Integra o banco relacional **MySQL / XAMPP** (`clinica_vida_plus`) ao backend modular em **Python**, com foco em segurança sobre **HTTPS**, controle de acesso por perfil e chave, confirmação dupla de senha (`2F` de senha), criptografia e hash seguro de senhas contra vazamento de dados, movimentação financeira, geolocalização, localização por CEP com complemento (rua e bairro), escalabilidade para alto volume de pacientes sem lentidão, backup em nuvem, contingência contra catástrofes e regras lógicas dos Passos 2 e 3.

---

## 1. Contexto e Situação-Problema

Com o rápido crescimento da cidade de São Lucas, a **Clínica Vida+** — especializada em consultas médicas e exames laboratoriais — enfrentava dificuldades críticas em suas rotinas diárias:

- Agendamentos realizados de forma manual, sem visibilidade clara da grade de dias, horários e salas de atendimento dos médicos especialistas;
- Dificuldade dos médicos no acompanhamento ágil e centralizado do histórico clínico e status de adimplência dos pacientes;
- Inconsistências nas cobranças de consultas, aplicação de descontos por convênios/planos de saúde, controle de exames complementares realizados na clínica e consolidação de relatórios gerenciais.

---

## 2. Objetivos e Requisitos do Sistema

### Requisitos Funcionais (RF)

- **RF01 — Gestão de Cadastros Base:** Cadastro, consulta, atualização e inativação de Pacientes (armazenando nome, idade, telefone e/ou `data_nascimento` para cálculo estatístico e perfil demográfico — atendendo no fluxo básico/CLI aos campos de nome, idade e telefone e expandindo no sistema completo com **CEP**, **complemento** com identificação de **rua** e **bairro**, além de **latitude**, **longitude** e `id_convenio`, persistidos no banco `clinica_vida_plus` e expostos via API e Templates), Médicos (com CRM, especialidade, identificação em uma das **05 salas de atendimento** da clínica e grade de dias/horários disponíveis), Especialidades (incluindo inicialmente **Cardiologia**, **Ortopedia**, **Dermatologia**, **Oftalmologia** e **Nutrição**, vinculadas às **05 salas de atendimento**, com **campo para inclusão de novas especialidades** quando a clínica inserir no quadro de médicos), Convênios/Planos de Saúde e Exames laboratoriais/clínicos.
- **RF02 — Agendamento Inteligente e Disponibilidade Médica:** Consulta de disponibilidade por especialidade, dia e horário do médico, com indicação da sala de atendimento (entre as **05 salas de atendimento** da clínica) ao paciente e gestão de status (`Agendado`, `Confirmado`, `Realizado`, `Cancelado`).
- **RF03 — Controle de Acesso Automático (Lógica Booleana):** Validação automatizada de elegibilidade antes da liberação do atendimento na recepção, persistindo e avaliando as condições lógicas `A` (paciente tem agendamento marcado), `B` (paciente está com documentos em dia — RG/CPF válidos), `C` (há médico disponível no horário) e `D` (paciente está em dia com pagamentos anteriores) no banco `clinica_vida_plus` e no backend Python para API e interface web:
  - **Consulta Normal:** liberada SE `(Tem agendamento E documentos OK E médico disponível) OU (Documentos OK E médico disponível E pagamentos em dia)` — equivalente a `(A and B and C) or (B and C and D)` / forma fatorada: `B and C and (A or D)`.
  - **Atendimento de Emergência:** liberado SE `(Há médico disponível) E (Tem documentos OU pagamentos em dia)` — equivalente a `C and (B or D)`.
- **RF04 — Registro de Atendimento, Convênios e Faturamento:** Registro clínico de evolução, aplicação automática das regras do convênio ou plano de saúde (ex.: valor/desconto da consulta de R$ 600,00 para R$ 530,00 para pacientes conveniados, conforme tabela do convênio), acréscimo de valores de exames complementares realizados na clínica e separação em relação ao status de pagamento em dia (adimplência) do paciente.
- **RF05 — Comunicação e Notificações:** Envio de confirmações de agendamento, lembretes de horário/sala e orientações de preparo de exames via E-mail (backend Python) e WhatsApp (link direto integrado).
- **RF06 — Relatórios Administrativos e Estatísticas:** Geração de indicadores gerenciais e listagem organizada de todos os pacientes cadastrados a partir do banco `clinica_vida_plus` e do backend Python, incluindo número total de pacientes cadastrados, idade média dos pacientes, identificação do paciente mais novo e mais velho, busca nominal por nome e faturamento mensal por especialidade/convênio para consumo em Templates HTML5/CSS3/JS e API.
- **RF07 — Autenticação, Confirmação Dupla de Senha (`2F` de Senha) e Controle de Acesso por Perfil:** Sistema de login com níveis de permissão distintos (`ADMIN`, `MEDICO`, `SECRETARIA` / Recepção e `Paciente`), validação por chave de autorização e **confirmação dupla de senha (`2F` de senha — confirmar/digitar a senha duas vezes)** no cadastro e na redefinição de senha antes de gerar o hash.

### Requisitos Não Funcionais (RNF)

- **RNF01 — Segurança e Privacidade (LGPD):** Tráfego de dados criptografado em trânsito via protocolo **HTTPS** (TLS/SSL), confirmação dupla de senha (`2F` de senha — senha digitada e confirmada duas vezes) e proteção de credenciais contra vazamento de dados por meio de derivação/hash criptográfico seguro (`PBKDF2_SHA256` com *salt* aleatório único por usuário, fator de custo/iterações elevado e verificação em tempo constante via `hmac.compare_digest`), sem armazenamento de senha em texto puro no banco de dados nem exposição reversível em caso de vazamento da base.
- **RNF02 — Escalabilidade, Disponibilidade, Integridade e Resiliência:** Backend em Python projetado para suportar alto volume de pacientes (crescimento contínuo/escalável da base sem degradação de desempenho ou lentidão) aliado à persistência relacional com integridade referencial rigorosa (`PK`/`FK`), índices adequados, consultas filtradas/paginadas, tratamento de transações ACID contra falhas de energia e rotinas de sincronização/backup em nuvem para recuperação contra desastres.
- **RNF03 — Usabilidade e Multiplataforma:** Interface intuitiva para operação rápida no posto de atendimento (Desktop/Web com HTML5, CSS3, JavaScript e Templates alimentados pelo backend Python/API), acesso responsivo para pacientes (Mobile/Web), aplicativo da **Clínica Vida+** e módulo protótipo CLI em Python funcionando em loop até o usuário escolher sair, com tratamento de erros de entrada, para rotinas de cadastro de pacientes (nome, idade, telefone), cálculo e exibição do número total de pacientes cadastrados, idade média dos pacientes, paciente mais novo e mais velho, busca de paciente pelo nome e exibição de todos os pacientes cadastrados de forma organizada (Passo 2).

---

## 3. Estrutura do Banco de Dados — Clínica Vida+ (`clinica_vida_plus`)

O banco de dados `clinica_vida_plus` obedece às regras dos Passos 2 e 3: armazena os dados de pacientes (`nome`, `idade`, `telefone` e campos expandidos) para cálculo de total, idade média, paciente mais novo e mais velho, busca por nome e listagem organizada, e persiste as variáveis lógicas (`A`, `B`, `C`, `D`) e a liberação de **CONSULTA NORMAL** e **EMERGÊNCIA** para o backend em Python, API e interface web.

### Tabelas Principais

| Tabela | Finalidade | Destaques de Estrutura |
| :--- | :--- | :--- |
| `usuario` | Credenciais, proteção criptográfica contra vazamento, confirmação dupla (`2F` de senha) e perfis de acesso | `senha_hash`, `algoritmo_hash` (`PBKDF2_SHA256`), `salt_senha` (aleatório por usuário), `custo_iteracoes`, confirmação dupla de senha (`2F` de senha), `perfil` (`MEDICO`, `SECRETARIA`, `ADMIN`), `ativo` |
| `historico_senha_usuario` | Auditoria e histórico de credenciais protegidas | Registra alterações de senha (com validação de `2F` de senha) com `senha_hash`, `salt_senha`, `custo_iteracoes` e `motivo_alteracao` |
| `chave_permissao` | Catálogo de chaves de autorização | `codigo_chave` único, `escopo_recurso`, `apenas_perfil_permitido`, `ativo` |
| `usuario_chave_permissao` | Vínculo entre usuário e chave | `token_chave_hash`, `concedida_em`, `expira_em`, `ativa` |
| `log_acesso_restrito` | Trilha de auditoria de acessos | Registra tentativas permitidas ou negadas com `id_usuario`, `codigo_chave`, `recurso_acessado` e `data_hora_evento` |
| `convenio` | Convênios e planos de saúde | `nome`, `codigo_ans`, `ativo` |
| `forma_pagamento` | Meios de pagamento | `DINHEIRO`, `CARTAO`, `PIX`, `CONVENIO` |
| `paciente` | Cadastro de pacientes (Passo 2: nome, idade, telefone, total, idade média, mais novo e mais velho, busca por nome e listagem organizada; e completo: CEP, complemento, rua, bairro, geolocalização) | `nome`, `cpf`, `idade`, `data_nascimento`, `telefone`, `cep`, `complemento`, `rua`, `bairro`, `latitude`, `longitude`, `id_convenio` (com índices para alto volume sem lentidão) |
| `medico` | Corpo clínico, **05 salas de atendimento** e especialidades | `id_usuario`, `nome`, `especialidade` (incluindo **Cardiologia**, **Ortopedia**, **Dermatologia**, **Oftalmologia**, **Nutrição** e **campo para inclusão de novas especialidades**), `crm`, `sala_atendimento` (entre as **05 salas**), `ativo` |
| `agenda_medico` | Disponibilidade de horários e sala de atendimento | `id_medico`, `data_agenda`, `hora_inicio`, `hora_fim`, `sala_atendimento` (entre as **05 salas**), `disponivel` |
| `agendamento` | Marcação de consultas | `data_consulta`, `hora_consulta`, `data_hora_agendamento` (gerada), `status_agendamento`, `valor_previsto` |
| `controle_acesso_atendimento` | Persistência das variáveis lógicas do Passo 3 (`A`: paciente tem agendamento marcado; `B`: paciente está com documentos em dia — RG/CPF válidos; `C`: há médico disponível no horário; `D`: paciente está em dia com pagamentos anteriores) e regras de **CONSULTA NORMAL** e **EMERGÊNCIA** | `id_paciente`, `id_agendamento` (opcional), `tipo_atendimento` (`CONSULTA_NORMAL` / `EMERGENCIA`), `var_a_agendamento_marcado`, `var_b_documentos_ok`, `var_c_medico_disponivel`, `var_d_pagamentos_em_dia`, `atendimento_liberado`, `data_hora_avaliacao` |
| `atendimento` | Registro clínico e evolução | Vinculado a agendamento, paciente e medico (`queixa_principal`, `evolucao_clinica`, `prescricao`, `cid_10`) |
| `exame` | Exames solicitados/realizados | `codigo_referencia`, `nome_exame`, `preco`, `data_solicitacao`, `status_exame` |
| `movimentacao_financeira` | Entradas e saídas financeiras | `tipo_movimentacao` (`ENTRADA` / `SAIDA`), `valor`, `data_movimentacao`, `hora_movimentacao`, `numero_comprovante` |
| `registro_backup_nuvem` | Controle de backups em nuvem | `tipo_gatilho`, `provedor_nuvem`, `bucket_ou_cofre`, `caminho_arquivo_remoto`, `hash_sha256`, `ponto_recuperacao_rpo_min` |
| `evento_contingencia_catastrofe` | Registro de falhas críticas e recuperação | `tipo_catastrofe`, `severidade`, `data_hora_ocorrencia`, `data_hora_recuperacao`, `modo_operacao_emergencia`, `acoes_executadas` |

### Relacionamentos e Integridade (`PK` / `FK` e Índices)

- **Chaves Primárias e Estrangeiras:** `paciente.id_convenio` referencia `convenio`; `medico.id_usuario` referencia `usuario`; `agenda_medico.id_medico` referencia `medico`; `agendamento` conecta `paciente`, `medico` e `agenda_medico`; `controle_acesso_atendimento` vincula-se a `paciente` e `agendamento`; `atendimento` e `exame` vinculam-se ao atendimento/agendamento, `paciente` e `medico`; `usuario_chave_permissao` e `log_acesso_restrito` ligam-se a `usuario` e `chave_permissao`; `movimentacao_financeira` associa-se à `forma_pagamento` e ao atendimento/agendamento.
- **Índices para Alto Volume:** índices em colunas de busca e filtro frequente (`paciente.nome`, `paciente.cpf`, `paciente.cep`, `agendamento.data_consulta`, `agendamento.status_agendamento`, `controle_acesso_atendimento.id_paciente`, `movimentacao_financeira.data_movimentacao`) para manter consultas rápidas mesmo com crescimento elevado da base.

### Views (VIEWs)

- `vw_prontuario_clinico_medico`: consolida dados de atendimento, paciente e medico com data/hora formatada (`%d/%m/%Y %H:%i`), `cid_10`, `queixa_principal`, `evolucao_clinica` e `prescricao`.
- `vw_relatorio_entrada_saida_pagamento`: agrupa `movimentacao_financeira` e `forma_pagamento` para `DINHEIRO`, `CARTAO` e `PIX`, calculando `total_entradas`, `total_saidas`, `saldo_liquido` e `qtd_lancamentos` por data e forma de pagamento.
- `vw_estatisticas_pacientes`: consolida no banco `clinica_vida_plus` o número total de pacientes cadastrados, a idade média dos pacientes e a identificação do paciente mais novo e mais velho para consumo direto pelo backend Python, API e Templates.

---

## 4. Arquitetura do Backend em Python e Tecnologias

### Módulos da Aplicação Python

- `config/database.py`: gerencia a conexão com o MySQL (`clinica_vida_plus`), definindo parâmetros de conexão, pool/consultas otimizadas para alto volume de pacientes e `connection_timeout` para evitar bloqueios em caso de indisponibilidade do servidor.
- `services/seguranca_service.py`: valida a **confirmação dupla de senha (`2F` de senha — confirmação da senha duas vezes)**, protege senhas contra vazamento de dados gerando e validando hashes com `PBKDF2_SHA256`, *salt* aleatório único e iterações configuradas (`custo_iteracoes`), compara hashes com `hmac.compare_digest` (sem guardar senha em texto puro ou reversível), confere chaves de permissão ativas, não expiradas e compatíveis com o perfil (`CHAVE_PRONTUARIO_MEDICO`, `CHAVE_FINANCEIRO_ENTRADA_SAIDA_SEC` e `CHAVE_BACKUP_NUVEM_CATASTROFE`) e grava auditoria em `log_acesso_restrito`.
- `services/paciente_service.py`: utiliza listas e dicionários para armazenar, cadastrar, buscar por nome e exibir de forma organizada todos os pacientes (Passo 2: cadastrar pacientes com nome, idade, telefone; calcular e exibir o número total de pacientes cadastrados, a idade média dos pacientes e o paciente mais novo e mais velho; permitir buscar um paciente pelo nome; exibir todos os pacientes cadastrados de forma organizada), persistindo no banco `clinica_vida_plus` e expondo para API/Templates (incluindo **CEP**, **complemento** indicando **rua** e **bairro**, além de `latitude`, `longitude` e `id_convenio`), aplicando estratégias escaláveis para lidar com grandes volumes de pacientes sem lentidão.
- `services/clinica_service.py`: persiste em `controle_acesso_atendimento` e executa a avaliação booleana do Passo 3 (`A`: Paciente tem agendamento marcado; `B`: Paciente está com documentos em dia — RG/CPF válidos; `C`: Há médico disponível no horário; `D`: Paciente está em dia com pagamentos anteriores — para **CONSULTA NORMAL**: `(Tem agendamento E documentos OK E médico disponível) OU (Documentos OK E médico disponível E pagamentos em dia)` / `(A and B and C) or (B and C and D)` / `B and C and (A or D)`; e para **EMERGÊNCIA**: `(Há médico disponível) E (Tem documentos OU pagamentos em dia)` / `C and (B or D)`) para a API e páginas/templates, gerencia a identificação e alocação nas **05 salas de atendimento** e as especialidades (**Cardiologia**, **Ortopedia**, **Dermatologia**, **Oftalmologia** e **Nutrição**, além de **campo para inclusão de novas especialidades** ao inserir médicos), realiza busca de médicos/especialidades com `LIMIT` e `MAX_EXECUTION_TIME`, formatação de data/hora (`DD/MM/YYYY` e `HH:MM`) e aviso de consulta próxima (até 60 minutos).
- `services/prontuario_service.py`: exige o perfil `MEDICO` e a chave `CHAVE_PRONTUARIO_MEDICO` (validada via `seguranca_service.py`) para consultar `vw_prontuario_clinico_medico`.
- `services/financeiro_service.py`: exige o perfil `SECRETARIA` e a chave `CHAVE_FINANCEIRO_ENTRADA_SAIDA_SEC` (validada via `seguranca_service.py`) para consultar `vw_relatorio_entrada_saida_pagamento` (`DINHEIRO`, `CARTAO` e `PIX`).
- `services/backup_service.py`: exige a chave `CHAVE_BACKUP_NUVEM_CATASTROFE` (validada via `seguranca_service.py`) para registrar snapshots em `registro_backup_nuvem` e ocorrências críticas em `evento_contingencia_catastrofe`.
- `main.py`: menu interativo em linha de comando (CLI) funcionando em **loop até o usuário escolher sair**, com **tratamento de erros de entrada**, para executar os fluxos do sistema (incluindo o menu de 5 opções do Passo 2: `1. Cadastrar paciente`, `2. Ver estatísticas`, `3. Buscar paciente`, `4. Listar todos os pacientes` e `5. Sair`, com exibição de confirmações, resultados de busca, listagem organizada e estatísticas) e alternar perfis de teste (`MEDICO`, `SECRETARIA`, `ADMIN`).

### Especificação das Chaves no Backend

No backend em Python, cada operação sensível exige a verificação cumulativa de:

1. **Perfil autenticado e ativo** (`MEDICO`, `SECRETARIA` ou `ADMIN`).
2. **Chave de autorização correspondente** (`CHAVE_PRONTUARIO_MEDICO`, `CHAVE_FINANCEIRO_ENTRADA_SAIDA_SEC` ou `CHAVE_BACKUP_NUVEM_CATASTROFE`).
3. **Estado da chave e do vínculo:** chave ativa (`ativo = 1`), vínculo vigente do usuário (`ativa = 1`) e dentro do prazo (`expira_em` nulo ou futuro).
4. **Registro obrigatório de auditoria:** toda tentativa (permitida ou negada) é gravada em `log_acesso_restrito`.

### Stack e Ferramentas

- **Linguagem Backend e API:** Python escalável para alto volume de pacientes sem lentidão (API RESTful e módulo CLI em Python).
- **Protocolo e Segurança em Trânsito:** Protocolo **HTTPS** (TLS/SSL) para criptografia do tráfego entre cliente, interface web/aplicativo e backend.
- **Plataformas:** Aplicação Desktop/Web, aplicativo da **Clínica Vida+** e acesso Mobile/Web para pacientes (sobre **HTTPS**).
- **Frontend / Interface:** HTML5, CSS3, JavaScript e Templates (servidos com segurança via **HTTPS** e alimentados pelo backend Python/API).
- **Padrão de Projeto:** Arquitetura em Camadas / MVC.
- **Banco de Dados e Nuvem:** MySQL / XAMPP em desenvolvimento, tráfego web/API protegido pelo protocolo **HTTPS**, sincronização/backup em nuvem e contingência contra falhas.
- **Comunicação Externa:** E-mail (`smtplib` nativo Python) e link direto WhatsApp (`wa.me`).
- **Ambiente e Gestão:** Visual Studio Code, Trello (Kanban/Scrum) e Git / GitHub.

---

## 5. Chaves de Permissão, Controle de Acesso e Regras Lógicas

| Código da Chave | Perfil Permitido | Escopo / Recurso Protegido |
| :--- | :--- | :--- |
| `CHAVE_PRONTUARIO_MEDICO` | `MEDICO` | Leitura de prontuários clínicos (`vw_prontuario_clinico_medico`) |
| `CHAVE_FINANCEIRO_ENTRADA_SAIDA_SEC` | `SECRETARIA` | Relatório de entradas e saídas por Dinheiro, Cartão e PIX (`vw_relatorio_entrada_saida_pagamento`) |
| `CHAVE_BACKUP_NUVEM_CATASTROFE` | `ADMIN` | Registro de backups em nuvem e eventos de contingência (`registro_backup_nuvem` / `evento_contingencia_catastrofe`) |

### Proteção Criptográfica das Senhas Contra Vazamento de Dados

Para tornar as senhas muito mais resistentes em caso de vazamento do banco de dados ou de backups:

- **Proibição de texto puro ou criptografia reversível para senhas:** a senha original nunca é salva em texto claro e não depende de cifra reversível comum; em vez disso, passa por derivação criptográfica com `PBKDF2_SHA256` e *salt* aleatório único por usuário.
- **Salt individual e fator de custo (`custo_iteracoes`):** cada senha recebe um *salt* aleatório próprio (impedindo ataques com tabelas arco-íris / *rainbow tables* ou quebra em massa por hash idêntico) e múltiplas iterações (`custo_iteracoes`) para tornar tentativas de força bruta computacionalmente custosas.
- **Confirmação dupla (`2F` de senha) e comparação segura:** o sistema exige digitar e confirmar a senha duas vezes antes de gerar o hash, e na autenticação realiza a verificação em tempo constante com `hmac.compare_digest`, registrando tentativas sensíveis em `log_acesso_restrito`.

Toda tentativa de acesso a esses recursos passa pela validação de usuário ativo, confirmação dupla de senha (`2F` de senha — confirmar a senha duas vezes) no fluxo de credenciais, perfil correspondente, chave ativa e não expirada, registrando o resultado em `log_acesso_restrito`.

### Regras Lógicas do Controle de Acesso (Passo 3)

Variáveis booleanas (`True` / `False`) persistidas em `controle_acesso_atendimento` e avaliadas no backend Python (para recepção, API e Templates) para determinar se o paciente pode ser atendido em Consulta Normal ou Emergência:

- `A`: Paciente tem agendamento marcado
- `B`: Paciente está com documentos em dia (RG/CPF válidos)
- `C`: Há médico disponível no horário
- `D`: Paciente está em dia com pagamentos anteriores

Regras de liberação:

- **CONSULTA NORMAL:** O paciente será atendido SE: `(Tem agendamento E documentos OK E médico disponível) OU (Documentos OK E médico disponível E pagamentos em dia)` — equivalente a `(A and B and C) or (B and C and D)` / forma fatorada: `B and C and (A or D)`.
- **EMERGÊNCIA:** O paciente será atendido SE: `(Há médico disponível) E (Tem documentos OU pagamentos em dia)` — equivalente a `C and (B or D)`.

Os cenários e a Tabela-Verdade dos Passos 1 a 3 ficam documentados em `docs/` para orientar os testes e a validação das regras no sistema.

---

## 6. Atendimento, Convênios, Faturamento e Pagamento em Dia (RF04)

O registro clínico e financeiro separa a regra do convênio da situação de adimplência do paciente:

- **Registro clínico e evolução:** vincula o atendimento ao paciente, ao médico e ao agendamento, registrando queixa principal, evolução clínica, prescrição e `cid_10`.
- **Regras de convênio/plano de saúde:** aplica automaticamente o valor ou regra definida pelo convênio vinculado ao paciente (ex.: ajuste da consulta de R$ 600,00 para R$ 530,00 conforme tabela do convênio), sem condicionar o benefício do convênio ao histórico de pagamento anterior.
- **Acréscimo de exames:** soma ao valor do atendimento os exames complementares solicitados ou realizados na clínica (`exame`).
- **Pagamento em dia (adimplência):** trata o status de pagamento em dia de forma independente para controle financeiro e critério de elegibilidade (`D` no Passo 3), sem misturá-lo à regra do convênio.

---

## 7. Tratamento de Data, Hora e Filtros (WHERE + TIME / DATETIME)

Parte do **agendamento das consultas** (`agendamento` e `agenda_medico`), o tratamento de datas, horários e filtros SQL segue estas regras para evitar erros de nomenclatura e consultas lentas ou sem filtro temporal:

- **Termo correto:** usa-se a cláusula `WHERE` para filtrar registros em consultas SQL, combinada com tipos e funções de data/hora (`DATE`, `TIME`, `DATETIME`, `DATE_FORMAT` e `TIMESTAMPDIFF`) — e não `wehere time` na criação das tabelas.
- **Definição na estrutura (`CREATE TABLE`):** na definição das tabelas do agendamento das consultas (como `agendamento` e `agenda_medico`), datas e horários ficam em colunas nativas (`DATE`, `TIME`, `DATETIME`) permitindo formatação com `DATE_FORMAT` (`%d/%m/%Y` e `%H:%i`), ordenação e cálculo de intervalos com `TIMESTAMPDIFF`.
- **Filtro e aviso de consulta próxima (`SELECT ... WHERE`):** nas consultas SQL do agendamento das consultas, o `WHERE` filtra registros relevantes (como agendamentos ativos, data/hora e status), enquanto funções de tempo como `TIMESTAMPDIFF` calculam os minutos restantes até o horário marcado para sinalizar consultas próximas (ex.: até 60 minutos).

---

## 8. Localização por CEP, Complemento e Geolocalização

- **CEP e Complemento (Rua e Bairro):** o cadastro e a consulta do paciente contemplam **CEP** e **complemento**, identificando **rua** e **bairro** para localizar e padronizar o endereço com precisão.
- **Dados armazenados:** **CEP**, **complemento**, **rua**, **bairro**, além de `latitude` e `longitude` no cadastro do paciente (`paciente` e `services/paciente_service.py`).
- **Resposta esperada da aplicação:** caso o sistema calcule distância, proximidade ou raio de atendimento, o retorno deve informar o endereço (`CEP`, `rua`, `bairro`, `complemento`), as coordenadas/distância calculada ou o status de elegibilidade/disponibilidade regional de forma clara ao usuário ou fluxo chamado.

---

## 9. Estrutura de Diretórios e Versionamento no GitHub

O repositório utiliza **Git** para controle de versão local e **GitHub** para armazenamento remoto, histórico de *commits*, *branches* e documentação colaborativa:

```text
plataforma-de-saude/
├── .git/                   # Repositório Git local (histórico de commits, branches e HEAD)
├── .github/                # Workflows/templates do GitHub (ex.: Pull Requests, Issues ou CI)
├── docs/                   # Documentação, Tabela-Verdade e evidências do projeto (Passos 1 a 3)
├── prototype_cli/          # Módulo Python CLI — Menu interativo, cadastros e estatísticas (Passo 2)
├── database/               # Scripts SQL do banco clinica_vida_plus e prints do phpMyAdmin
├── src/                    # Código-fonte da aplicação principal (Controllers, Models, Services, Views)
├── app/                    # Aplicativo da Clínica Vida+ (interface e funcionalidades para acesso móvel/web)
├── .gitattributes          # Padronização de quebras de linha e atributos de arquivos no Git
├── .gitignore              # Exclusão de arquivos temporários, ambientes virtuais e caches
├── requirements.txt        # Dependências do ambiente Python
└── README.md               # Documentação principal do repositório
```

---

## 10. Detalhamento do Passo 2 e do Passo 3 (Projeto Integrado)

Na arquitetura do sistema, os requisitos dos Passos 2 e 3 são persistidos no banco `clinica_vida_plus` (`paciente`, `vw_estatisticas_pacientes` e `controle_acesso_atendimento`) e processados pelo backend em **Python** para alimentar tanto a **API** quanto as páginas em **HTML5, CSS3, JavaScript e Templates**, além de permanecerem registrados abaixo como referência do projeto:

### Passo 2 — Cadastro de Pacientes e Estatísticas Básicas

- **Situação:** A **Sra. Helena** precisa de um sistema simples para cadastrar pacientes e calcular algumas estatísticas básicas da clínica.
- **Problema:** Desenvolva um programa em Python que:
  1. Permita cadastrar informações de pacientes (nome, idade, telefone).
  2. Calcule e exiba:
     - O número total de pacientes cadastrados;
     - A idade média dos pacientes;
     - O paciente mais novo e mais velho.
  3. Permita buscar um paciente pelo nome.
  4. Exiba todos os pacientes cadastrados de forma organizada.
- **Requisitos técnicos:**
  - Use listas e dicionários para armazenar os dados.
  - Implemente um menu simples para navegação.
  - Trate possíveis erros de entrada.
  - O programa deve funcionar em loop até o usuário escolher sair.
- **Exemplo de execução esperada:**

```text
=== SISTEMA CLÍNICA VIDA+ ===
1. Cadastrar paciente
2. Ver estatísticas
3. Buscar paciente
4. Listar todos os pacientes
5. Sair
Escolha uma opção: 1
Nome do paciente: João Silva
Idade: 45
Telefone: (11) 99999-9999
Paciente cadastrado com sucesso!
```

### Passo 3 — Controle de Acesso Automático (Lógica Booleana)

A **Clínica Vida+** está implementando um sistema de controle de acesso automático para determinar se um paciente pode ser atendido. O sistema deve considerar múltiplas condições antes de liberar o atendimento.

O sistema de controle precisa verificar as seguintes condições para liberar o atendimento:

- **Variáveis lógicas:**
  - `A`: Paciente tem agendamento marcado
  - `B`: Paciente está com documentos em dia (RG/CPF válidos)
  - `C`: Há médico disponível no horário
  - `D`: Paciente está em dia com pagamentos anteriores
- **Regras do sistema:**
  - **Para CONSULTA NORMAL:** O paciente será atendido SE:
    `(Tem agendamento E documentos OK E médico disponível) OU (Documentos OK E médico disponível E pagamentos em dia)`
  - **Para EMERGÊNCIA:** O paciente será atendido SE:
    `(Há médico disponível) E (Tem documentos OU pagamentos em dia)`
