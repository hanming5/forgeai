export const translations = {
  en: {
    // Navigation
    nav_features: "Features",
    nav_quickstart: "Quick Start",
    nav_builder: "Model Builder",
    nav_api: "API Docs",
    nav_examples: "Examples",
    nav_faq: "FAQ",

    // Hero Section
    hero_badge: "Audit Verified v0.5.0: 246/246 Automated Checks Passed (0 Failures)",
    hero_title_1: "Forge Intelligent Strategies",
    hero_title_2: "With Zero Latency.",
    hero_subtitle: "Build, train, and deploy LSTM, GRU, Conv1D, and Multi-Class neural networks directly inside MetaTrader 5. No external Python scripts, no DLLs, no inter-process communication overhead — pure native MQL5 performance.",
    btn_get_started: "Get Started",
    btn_model_builder: "Model Builder",

    // Hero Stats
    stat_latency_lbl: "CInferenceEngine Tick Latency",
    stat_layers_lbl: "Full BPTT Sequence Memory",
    stat_multiclass_lbl: "BUY / SELL / HOLD Heads",
    stat_purged_lbl: "CPurgedKFold Leak-Free Split",

    // Hero Code Tabs
    tab_build: "1. Build LSTM & Softmax",
    tab_ontick: "2. Zero-Latency OnTick",
    tab_dag: "3. Functional DAG API",
    copy_btn: "Copy",
    copied_btn: "Copied!",

    // Features Section
    features_title: "Engineered For Quants & Traders",
    features_subtitle: "Everything you need to build production-grade AI trading systems inside MetaTrader 5.",
    f1_title: "Native MQL5 Execution",
    f1_desc: "Runs 100% natively in MQL5 using optimized matrix primitives. Eliminates latency, DLL dependencies, and complex external server setups.",
    f2_title: "Recurrent Layers (LSTM & GRU)",
    f2_desc: "Full Backpropagation Through Time (BPTT) for sequence memory. Process historical price sequences natively inside MQL5.",
    f3_title: "1D Temporal Convolution (Conv1D)",
    f3_desc: "Extract feature patterns over sliding temporal windows using 1D convolutional kernels and max-pooling layers.",
    f4_title: "Inference Engine (~1.8 µs)",
    f4_desc: "Dedicated CInferenceEngine freezes model weight graphs for zero-overhead tick processing inside OnTick() without memory allocation lag.",
    f5_title: "Multi-Class & Softmax Jacobian",
    f5_desc: "Full Jacobian CSoftmaxLayer and CCategoricalCrossEntropy for reliable 3-state (BUY / SELL / HOLD) classification models.",
    f6_title: "Purged Time-Series Cross Validation",
    f6_desc: "CPurgedKFold with purge and embargo windows prevents look-ahead leakage and overlapping sample bias during model validation.",

    // Quick Start Section
    quickstart_title: "Quick Start Guide",
    quickstart_subtitle: "Deploy your first AI Expert Advisor in 4 simple steps.",
    step1_title: "Include ForgeAI Headers",
    step1_desc: "Download the latest release and copy the ForgeAI/ folder into MQL5/Include/. Include it at the top of your EA script.",
    step2_title: "Normalize Market Data",
    step2_desc: "Scale technical indicators or price action features using CMinMaxNormalizer or CZScoreNormalizer to ensure stable convergence.",
    step3_title: "Define & Train Architecture",
    step3_desc: "Construct a sequential model with LSTM, GRU, Conv1D, or Dense layers, compile with Adam or AdamW, and fit using MQL5 matrices.",
    step4_title: "Execute Live In OnTick()",
    step4_desc: "Freeze your model into CInferenceEngine for real-time tick signals with ~1.8 µs latency during live execution.",

    // Interactive Model Builder
    builder_title: "Interactive Model Builder",
    builder_subtitle: "Design your neural network architecture visually and generate production MQL5 code in real-time.",
    lbl_input_size: "Input Vector Size (Features)",
    lbl_optimizer: "Optimizer",
    lbl_lr: "Learning Rate",
    lbl_loss: "Loss Function",
    btn_reset: "Reset",
    graph_header: "Visual Network Graph",
    code_header: "Generated MQL5 Code",
    btn_copy_code: "Copy Code",

    // API Reference
    api_title: "API Documentation",
    api_subtitle: "Complete reference manual for all core classes and modules in ForgeAI v0.5.0.",
    search_placeholder: "Search API classes or methods (e.g., CLSTMLayer, CModel, CSoftmaxLayer)...",
    cat_all: "All Modules",
    cat_models: "Models",
    cat_layers: "Layers",
    cat_inference: "Inference",
    cat_optimizers: "Optimizers",
    cat_feedback: "Online ML",
    cat_utils: "Utils & Data",

    // Showcase
    examples_title: "Production EA Showcase",
    examples_subtitle: "Real-world Expert Advisors built with ForgeAI included in the repository.",
    ea1_desc: "Production Multi-Class (BUY / SELL / HOLD) Expert Advisor combining CLSTMLayer, CSoftmaxLayer, CCategoricalCrossEntropy, and CInferenceEngine.",
    ea2_desc: "XAUUSD (Gold) Expert Advisor utilizing CAutoFeedback and CReplayBuffer for continuous online model weight updates after closed trades.",
    ea3_desc: "Advanced neural EA combining support/resistance liquidity zone detection with high-dimensional feature importance vector validation.",

    // FAQ
    faq_title: "Frequently Asked Questions",
    faq_subtitle: "Common questions about ForgeAI framework and implementation in MetaTrader 5.",
    q1: "Does ForgeAI require Python or external DLL dependencies?",
    a1: "No! ForgeAI is written 100% in native MQL5 using MT5's high-performance matrix and vector math functions. It does not require Python, DLLs, ONNX runtimes, or external web API calls, eliminating inter-process latency and security concerns.",
    q2: "Does ForgeAI support Recurrent (LSTM/GRU) and Conv1D layers?",
    a2: "Yes! In v0.5.0, ForgeAI provides native CLSTMLayer and CGRULayer with complete Backpropagation Through Time (BPTT), as well as 1D temporal convolution (CConv1DLayer) and max pooling.",
    q3: "How fast is inference execution during OnTick()?",
    a3: "With CInferenceEngine, the model weight graph is frozen and memory buffers are pre-allocated. Forward predictions run in ~1.8 microseconds per tick (0.0ms delay), making it ideal for high-frequency tick processing.",

    // Footer
    footer_desc: "Native, high-performance deep learning framework for MQL5 & MetaTrader 5.",
    col_nav: "Navigation",
    col_resources: "Resources",
    col_ecosystem: "Ecosystem",
    copyright: "© 2026 ForgeAI Contributors. Released under the MIT License."
  },

  es: {
    // Navigation
    nav_features: "Características",
    nav_quickstart: "Inicio Rápido",
    nav_builder: "Creador de Modelos",
    nav_api: "Docs API",
    nav_examples: "Ejemplos",
    nav_faq: "Preguntas Frecuentes",

    // Hero Section
    hero_badge: "Auditoría Verificada v0.5.0: 246/246 Pruebas Superadas (0 Fallos)",
    hero_title_1: "Forja Estrategias Inteligentes",
    hero_title_2: "Con Latencia Cero.",
    hero_subtitle: "Crea, entrena y despliega redes neuronales LSTM, GRU, Conv1D y Multiclase directamente dentro de MetaTrader 5. Sin scripts de Python externos, sin DLLs, sin sobrecarga de comunicación entre procesos — rendimiento MQL5 puramente nativo.",
    btn_get_started: "Comenzar Ahora",
    btn_model_builder: "Construir Modelo",

    // Hero Stats
    stat_latency_lbl: "Latencia por Tick CInferenceEngine",
    stat_layers_lbl: "Memoria Secuencial BPTT Completa",
    stat_multiclass_lbl: "Cabezales COMPRA / VENTA / ESPERA",
    stat_purged_lbl: "División Sin Fugas CPurgedKFold",

    // Hero Code Tabs
    tab_build: "1. Crear LSTM y Softmax",
    tab_ontick: "2. OnTick con Latencia Cero",
    tab_dag: "3. API Funcional DAG",
    copy_btn: "Copiar",
    copied_btn: "¡Copiado!",

    // Features Section
    features_title: "Diseñado para Quants y Traders",
    features_subtitle: "Todo lo que necesitas para construir sistemas de trading con IA de nivel institucional en MetaTrader 5.",
    f1_title: "Ejecución Nativa en MQL5",
    f1_desc: "Se ejecuta 100% de forma nativa en MQL5 utilizando primitivas matriciales optimizadas. Elimina la latencia, las dependencias de DLL y las complejas configuraciones de servidores externos.",
    f2_title: "Capas Recurrentes (LSTM y GRU)",
    f2_desc: "Backpropagation Through Time (BPTT) completo para memoria de secuencia. Procesa secuencias de precios históricas de forma nativa en MQL5.",
    f3_title: "Convolución Temporal 1D (Conv1D)",
    f3_desc: "Extrae patrones de características en ventanas temporales deslizantes utilizando núcleos de convolución 1D y capas de max-pooling.",
    f4_title: "Motor de Inferencia (~1.8 µs)",
    f4_desc: "El CInferenceEngine dedicado congela el grafo de pesos del modelo para un procesamiento de ticks sin sobrecarga dentro de OnTick() sin retrasos de asignación de memoria.",
    f5_title: "Jacobiano Multiclase y Softmax",
    f5_desc: "CSoftmaxLayer con matriz jacobiana exacta y CCategoricalCrossEntropy para modelos de clasificación confiables de 3 estados (COMPRA / VENTA / ESPERA).",
    f6_title: "Validación Cruzada Temporal Purgada",
    f6_desc: "CPurgedKFold con ventanas de purgado y embargo previene fugas de anticipación (look-ahead) y sesgos de muestras superpuestas durante la validación del modelo.",

    // Quick Start Section
    quickstart_title: "Guía de Inicio Rápido",
    quickstart_subtitle: "Despliega tu primer Expert Advisor con IA en 4 sencillos pasos.",
    step1_title: "Incluir Cabeceras de ForgeAI",
    step1_desc: "Descarga la última versión y copia la carpeta ForgeAI/ dentro de MQL5/Include/. Inclúyela al inicio de tu script de EA.",
    step2_title: "Normalizar Datos de Mercado",
    step2_desc: "Escala indicadores técnicos o características de price action usando CMinMaxNormalizer o CZScoreNormalizer para garantizar una convergencia estable.",
    step3_title: "Definir y Entrenar la Arquitectura",
    step3_desc: "Construye un modelo secuencial con capas LSTM, GRU, Conv1D o Dense, compílalo con Adam o AdamW y entrénalo con matrices MQL5.",
    step4_title: "Ejecutar en Vivo en OnTick()",
    step4_desc: "Congela tu modelo en CInferenceEngine para señales de tick en tiempo real con una latencia de ~1.8 µs durante la ejecución en vivo.",

    // Interactive Model Builder
    builder_title: "Creador de Modelos Interactivo",
    builder_subtitle: "Diseña visualmente tu arquitectura de red neuronal y genera código MQL5 listo para producción en tiempo real.",
    lbl_input_size: "Tamaño Vector Entrada (Características)",
    lbl_optimizer: "Optimizador",
    lbl_lr: "Tasa de Aprendizaje (LR)",
    lbl_loss: "Función de Pérdida",
    btn_reset: "Reiniciar",
    graph_header: "Grafo Visual de la Red",
    code_header: "Código MQL5 Generado",
    btn_copy_code: "Copiar Código",

    // API Reference
    api_title: "Documentación de la API",
    api_subtitle: "Manual de referencia completo para todas las clases y módulos principales en ForgeAI v0.5.0.",
    search_placeholder: "Buscar clases o métodos de la API (ej., CLSTMLayer, CModel, CSoftmaxLayer)...",
    cat_all: "Todos los Módulos",
    cat_models: "Modelos",
    cat_layers: "Capas",
    cat_inference: "Inferencia",
    cat_optimizers: "Optimizadores",
    cat_feedback: "ML En Vivo",
    cat_utils: "Utilidades y Datos",

    // Showcase
    examples_title: "Demostración de EAs en Producción",
    examples_subtitle: "Expert Advisors del mundo real construidos con ForgeAI e incluidos en el repositorio.",
    ea1_desc: "Expert Advisor Multiclase (COMPRA / VENTA / ESPERA) de producción que combina CLSTMLayer, CSoftmaxLayer, CCategoricalCrossEntropy y CInferenceEngine.",
    ea2_desc: "Expert Advisor para XAUUSD (Oro) que utiliza CAutoFeedback y CReplayBuffer para actualizaciones continuas de pesos en línea tras operaciones cerradas.",
    ea3_desc: "EA neuronal avanzado que combina detección de zonas de liquidez de soporte/resistencia con validación de vectores de importancia de características de alta dimensión.",

    // FAQ
    faq_title: "Preguntas Frecuentes",
    faq_subtitle: "Respuestas a preguntas habituales sobre el framework ForgeAI y su implementación en MetaTrader 5.",
    q1: "¿ForgeAI requiere Python o dependencias de DLL externas?",
    a1: "¡No! ForgeAI está escrito 100% en MQL5 nativo utilizando las funciones avanzadas de cálculo matricial y vectorial de MT5. No requiere Python, DLLs, ONNX ni llamadas a APIs web externas, eliminando problemas de latencia e inseguridad.",
    q2: "¿ForgeAI admite capas Recurrentes (LSTM/GRU) y Conv1D?",
    a2: "¡Sí! En la versión v0.5.0, ForgeAI proporciona CLSTMLayer y CGRULayer nativas con Backpropagation Through Time (BPTT) completo, así como convolución temporal 1D (CConv1DLayer) y max pooling.",
    q3: "¿Qué tan rápida es la inferencia durante OnTick()?",
    a3: "Con CInferenceEngine, el grafo de pesos del modelo se congela y los búferes de memoria se preasignan. Las predicciones avanzadas se ejecutan en ~1.8 microsegundos por tick (0.0 ms de retraso), ideal para trading de alta frecuencia.",

    // Footer
    footer_desc: "Framework nativo de aprendizaje profundo de alto rendimiento para MQL5 y MetaTrader 5.",
    col_nav: "Navegación",
    col_resources: "Recursos",
    col_ecosystem: "Ecosistema",
    copyright: "© 2026 Colaboradores de ForgeAI. Publicado bajo Licencia MIT."
  },

  pt: {
    // Navigation
    nav_features: "Recursos",
    nav_quickstart: "Início Rápido",
    nav_builder: "Construtor de Modelos",
    nav_api: "Documentação API",
    nav_examples: "Exemplos",
    nav_faq: "Perguntas Frequentes",

    // Hero Section
    hero_badge: "Auditoria Verificada v0.5.0: 246/246 Testes Concluídos (0 Falhas)",
    hero_title_1: "Forje Estratégias Inteligentes",
    hero_title_2: "Com Latência Zero.",
    hero_subtitle: "Crie, treine e implante redes neurais LSTM, GRU, Conv1D e Multiclasse diretamente no MetaTrader 5. Sem scripts externos em Python, sem DLLs, sem sobrecarga de comunicação entre processos — puro desempenho nativo MQL5.",
    btn_get_started: "Começar Agora",
    btn_model_builder: "Construtor de Modelos",

    // Hero Stats
    stat_latency_lbl: "Latência por Tick CInferenceEngine",
    stat_layers_lbl: "Memória Sequencial BPTT Completa",
    stat_multiclass_lbl: "Saídas COMPRA / VENDA / AGUARDAR",
    stat_purged_lbl: "Divisão Sem Vazamentos CPurgedKFold",

    // Hero Code Tabs
    tab_build: "1. Criar LSTM e Softmax",
    tab_ontick: "2. OnTick com Latência Zero",
    tab_dag: "3. API Funcional DAG",
    copy_btn: "Copiar",
    copied_btn: "Copiado!",

    // Features Section
    features_title: "Projetado Para Quants e Traders",
    features_subtitle: "Tudo o que você precisa para construir sistemas de trading com IA de nível institucional no MetaTrader 5.",
    f1_title: "Execução Nativa em MQL5",
    f1_desc: "Executa 100% nativamente em MQL5 usando primitivas matriciais otimizadas. Elimina latência, dependências de DLL e configurações complexas de servidores externos.",
    f2_title: "Camadas Recorrentes (LSTM e GRU)",
    f2_desc: "Backpropagation Through Time (BPTT) completo para memória sequencial. Processe sequências históricas de preços nativamente no MQL5.",
    f3_title: "Convolução Temporal 1D (Conv1D)",
    f3_desc: "Extraia padrões de recursos em janelas temporais deslizantes usando núcleos de convolução 1D e camadas de max-pooling.",
    f4_title: "Motor de Inferência (~1.8 µs)",
    f4_desc: "O CInferenceEngine dedicado congela o grafo de pesos do modelo para processamento de ticks sem latência dentro do OnTick().",
    f5_title: "Jacobiano Multiclasse e Softmax",
    f5_desc: "CSoftmaxLayer com matriz jacobiana exata e CCategoricalCrossEntropy para modelos de classificação confiáveis de 3 estados.",
    f6_title: "Validação Cruzada Purgada",
    f6_desc: "CPurgedKFold com janelas de purga e embargo evita vazamentos temporais e viés de amostras sobrepostas durante a validação.",

    // Quick Start Section
    quickstart_title: "Guia de Início Rápido",
    quickstart_subtitle: "Implante seu primeiro Expert Advisor com IA em 4 passos simples.",
    step1_title: "Incluir Cabeçalhos do ForgeAI",
    step1_desc: "Baixe a versão mais recente e copie a pasta ForgeAI/ para MQL5/Include/. Inclua no topo do seu script de EA.",
    step2_title: "Normalizar Dados de Mercado",
    step2_desc: "Escalone indicadores técnicos ou recursos de price action usando CMinMaxNormalizer ou CZScoreNormalizer.",
    step3_title: "Definir e Treinar a Arquitetura",
    step3_desc: "Construa um modelo sequencial com camadas LSTM, GRU, Conv1D ou Dense, compile com Adam ou AdamW e treine com matrizes MQL5.",
    step4_title: "Executar em Tempo Real no OnTick()",
    step4_desc: "Congele seu modelo no CInferenceEngine para sinais em tempo real com latência de ~1.8 µs durante a execução ao vivo.",

    // Interactive Model Builder
    builder_title: "Construtor de Modelos Interativo",
    builder_subtitle: "Projete visualmente sua arquitetura de rede neural e gere código MQL5 pronto para produção em tempo real.",
    lbl_input_size: "Tamanho do Vetor de Entrada",
    lbl_optimizer: "Otimizador",
    lbl_lr: "Taxa de Aprendizado (LR)",
    lbl_loss: "Função de Perda",
    btn_reset: "Redefinir",
    graph_header: "Gráfico Visual da Rede Neural",
    code_header: "Código MQL5 Gerado",
    btn_copy_code: "Copiar Código",

    // API Reference
    api_title: "Documentação da API",
    api_subtitle: "Manual de referência completo para todas as classes e módulos principais do ForgeAI v0.5.0.",
    search_placeholder: "Pesquisar classes ou métodos da API...",
    cat_all: "Todos os Módulos",
    cat_models: "Modelos",
    cat_layers: "Camadas",
    cat_inference: "Inferência",
    cat_optimizers: "Otimizadores",
    cat_feedback: "ML Online",
    cat_utils: "Utilitários",

    // Showcase
    examples_title: "Demonstração de EAs em Produção",
    examples_subtitle: "Expert Advisors reais construídos com ForgeAI incluídos no repositório.",
    ea1_desc: "Expert Advisor Multiclasse de produção (COMPRA / VENDA / AGUARDAR) combinando CLSTMLayer, CSoftmaxLayer e CInferenceEngine.",
    ea2_desc: "Expert Advisor para XAUUSD (Ouro) utilizando CAutoFeedback e CReplayBuffer para atualizações contínuas de pesos em tempo real.",
    ea3_desc: "EA neural avançado combinando detecção de zonas de liquidez com validação de vetores de importância de recursos.",

    // FAQ
    faq_title: "Perguntas Frequentes",
    faq_subtitle: "Perguntas comuns sobre o framework ForgeAI e sua implementação no MetaTrader 5.",
    q1: "O ForgeAI requer Python ou dependências DLL externas?",
    a1: "Não! O ForgeAI é 100% escrito em MQL5 nativo usando funções matriciais de alto desempenho do MT5. Não requer Python, DLLs ou APIs externas.",
    q2: "O ForgeAI suporta camadas Recorrentes (LSTM/GRU) e Conv1D?",
    a2: "Sim! Na versão v0.5.0, o ForgeAI oferece CLSTMLayer e CGRULayer nativas com BPTT completo, além de convolução temporal 1D e max pooling.",
    q3: "Qual a velocidade da inferência no OnTick()?",
    a3: "Com o CInferenceEngine, o grafo do modelo é congelado e os búferes pré-alocados. A predição é executada em ~1.8 microssegundos por tick.",

    // Footer
    footer_desc: "Framework nativo de aprendizado profundo de alto desempenho para MQL5 e MetaTrader 5.",
    col_nav: "Navegação",
    col_resources: "Recursos",
    col_ecosystem: "Ecossistema",
    copyright: "© 2026 Contribuidores do ForgeAI. Publicado sob a Licença MIT."
  },

  ru: {
    // Navigation
    nav_features: "Возможности",
    nav_quickstart: "Быстрый Старт",
    nav_builder: "Конструктор Моделей",
    nav_api: "Документация API",
    nav_examples: "Примеры",
    nav_faq: "Частые Вопросы",

    // Hero Section
    hero_badge: "Проверено аудитом v0.5.0: 246/246 автотестов пройдено (0 ошибок)",
    hero_title_1: "Интеллектуальные Стратегии",
    hero_title_2: "С Нулевой Задержкой.",
    hero_subtitle: "Создавайте, обучайте и развертывайте нейросети LSTM, GRU, Conv1D и Multi-Class непосредственно внутри MetaTrader 5. Без сторонних Python-скриптов, DLL и задержек связи — чистая нативная производительность MQL5.",
    btn_get_started: "Начать Работу",
    btn_model_builder: "Конструктор Моделей",

    // Hero Stats
    stat_latency_lbl: "Задержка тика CInferenceEngine",
    stat_layers_lbl: "Полная память последовательностей BPTT",
    stat_multiclass_lbl: "Выходы ПОКУПКА / ПРОДАЖА / УДЕРЖАНИЕ",
    stat_purged_lbl: "Разделение CPurgedKFold без утечек",

    // Hero Code Tabs
    tab_build: "1. Сборка LSTM и Softmax",
    tab_ontick: "2. OnTick с нулевой задержкой",
    tab_dag: "3. Функциональный API DAG",
    copy_btn: "Копировать",
    copied_btn: "Скопировано!",

    // Features Section
    features_title: "Создано для Квантов и Трейдеров",
    features_subtitle: "Все необходимое для создания профессиональных торговых систем с ИИ в MetaTrader 5.",
    f1_title: "Нативное выполнение в MQL5",
    f1_desc: "Работает на 100% нативно в MQL5 на оптимизированных матричных примитивах. Исключает задержки, зависимости от DLL и внешние серверы.",
    f2_title: "Рекуррентные слои (LSTM и GRU)",
    f2_desc: "Полное обратное распространение во времени (BPTT) для памяти последовательностей цен прямо в MQL5.",
    f3_title: "1D Временная конволюция (Conv1D)",
    f3_desc: "Извлечение паттернов факторов по скользящим временным окнам с помощью 1D сверточных ядер и слоев max-pooling.",
    f4_title: "Движок инференса (~1.8 мкс)",
    f4_desc: "Специализированный CInferenceEngine замораживает граф весов модели для обработки тиков без задержек в OnTick().",
    f5_title: "Мультикласс и якобиан Softmax",
    f5_desc: "CSoftmaxLayer с точной матрицей Якоби и CCategoricalCrossEntropy для классификации на 3 состояния (BUY / SELL / HOLD).",
    f6_title: "Очищенная временная кросс-валидация",
    f6_desc: "CPurgedKFold с окнами очистки и эмбарго предотвращает утечки данных из будущего при валидации моделей.",

    // Quick Start Section
    quickstart_title: "Руководство по Быстрому Старту",
    quickstart_subtitle: "Разверните вашего первого торгового робота с ИИ за 4 шага.",
    step1_title: "Подключите заголовочные файлы ForgeAI",
    step1_desc: "Скачайте релиз и скопируйте папку ForgeAI/ в MQL5/Include/. Подключите в начале вашего EA-скрипта.",
    step2_title: "Нормализуйте рыночные данные",
    step2_desc: "Масштабируйте технические индикаторы с помощью CMinMaxNormalizer или CZScoreNormalizer для стабильной сходимости.",
    step3_title: "Определите и обучите архитектуру",
    step3_desc: "Соберите последовательную модель с LSTM, GRU, Conv1D или Dense слоями, скомпилируйте с Adam и обучите на матрицах MQL5.",
    step4_title: "Запустите в реальном времени в OnTick()",
    step4_desc: "Заморозьте модель в CInferenceEngine для получения сигналов в реальном времени с задержкой ~1.8 мкс.",

    // Interactive Model Builder
    builder_title: "Интерактивный Конструктор Моделей",
    builder_subtitle: "Визуально проектируйте архитектуру нейросети и генерируйте MQL5 код в режиме реального времени.",
    lbl_input_size: "Размер входного вектора (Факторы)",
    lbl_optimizer: "Оптимизатор",
    lbl_lr: "Скорость обучения (LR)",
    lbl_loss: "Функция потерь",
    btn_reset: "Сброс",
    graph_header: "Граф нейросети",
    code_header: "Сгенерированный MQL5 код",
    btn_copy_code: "Скопировать код",

    // API Reference
    api_title: "Документация API",
    api_subtitle: "Полный справочник по всем базовым классам и модулям ForgeAI v0.5.0.",
    search_placeholder: "Поиск классов или методов API (напр. CLSTMLayer, CModel, CSoftmaxLayer)...",
    cat_all: "Все модули",
    cat_models: "Модели",
    cat_layers: "Слои",
    cat_inference: "Инференс",
    cat_optimizers: "Оптимизаторы",
    cat_feedback: "Онлайн МО",
    cat_utils: "Утилиты",

    // Showcase
    examples_title: "Примеры Торговых Роботов",
    examples_subtitle: "Реальные Expert Advisors, созданные на ForgeAI и включенные в репозиторий.",
    ea1_desc: "Мультиклассовый (BUY / SELL / HOLD) робот, объединяющий CLSTMLayer, CSoftmaxLayer и CInferenceEngine.",
    ea2_desc: "Робот для XAUUSD (Золото), использующий CAutoFeedback и CReplayBuffer для непрерывного обновления весов онлайн.",
    ea3_desc: "Продвинутый нейросетевой советник, сочетающий детекцию зон ликвидности и проверку важности факторов.",

    // FAQ
    faq_title: "Часто Задаваемые Вопросы",
    faq_subtitle: "Ответы на популярные вопросы о фреймворке ForgeAI и его интеграции в MetaTrader 5.",
    q1: "Требует ли ForgeAI установки Python или внешних DLL?",
    a1: "Нет! ForgeAI написан на 100% на нативном MQL5 с использованием высокопроизводительных матричных функций MT5. Он не требует Python, DLL или сторонних веб-API.",
    q2: "Поддерживает ли ForgeAI рекуррентные (LSTM/GRU) и Conv1D слои?",
    a2: "Да! В версии v0.5.0 доступные нативные слои CLSTMLayer и CGRULayer с полным BPTT, а также 1D свертка и max pooling.",
    q3: "Насколько быстро происходит инференс в OnTick()?",
    a3: "Благодаря CInferenceEngine граф весов заморожен, а буферы памяти выделены заранее. Прямой проход выполняется всего за ~1.8 микросекунд за тик.",

    // Footer
    footer_desc: "Нативный высокопроизводительный фреймворк глубокого обучения для MQL5 и MetaTrader 5.",
    col_nav: "Навигация",
    col_resources: "Ресурсы",
    col_ecosystem: "Экосистема",
    copyright: "© 2026 Разработчики ForgeAI. Распространяется под лицензией MIT."
  },

  zh: {
    // Navigation
    nav_features: "核心特性",
    nav_quickstart: "快速入门",
    nav_builder: "模型构建器",
    nav_api: "API 文档",
    nav_examples: "实战示例",
    nav_faq: "常见问题",

    // Hero Section
    hero_badge: "审计验证 v0.5.0: 246/246 自动化测试全部通过 (0 失败)",
    hero_title_1: "构建智能量化交易策略",
    hero_title_2: "实现零延迟执行。",
    hero_subtitle: "直接在 MetaTrader 5 内部构建、训练和部署 LSTM、GRU、Conv1D 及多分类神经网络。无需外部 Python 脚本、无需 DLL、无进程间通信开销 — 纯原生 MQL5 高能表现。",
    btn_get_started: "立即开始",
    btn_model_builder: "模型构建器",

    // Hero Stats
    stat_latency_lbl: "CInferenceEngine Tick 预测延迟",
    stat_layers_lbl: "完整 BPTT 时序记忆能力",
    stat_multiclass_lbl: "买入 / 卖出 / 观望 三态分类",
    stat_purged_lbl: "CPurgedKFold 无未来信息泄露分割",

    // Hero Code Tabs
    tab_build: "1. 构建 LSTM 与 Softmax",
    tab_ontick: "2. 零延迟 OnTick 预测",
    tab_dag: "3. 函数式 DAG API",
    copy_btn: "复制",
    copied_btn: "已复制！",

    // Features Section
    features_title: "专为量化团队与交易员打造",
    features_subtitle: "在 MetaTrader 5 内部构建生产级 AI 交易系统所需的一切功能。",
    f1_title: "原生 MQL5 矩阵执行",
    f1_desc: "100% 原生运行于 MQL5 优化矩阵原语之上。彻底消除延迟、DLL 依赖和复杂的外部服务器架构。",
    f2_title: "循环神经网络层 (LSTM & GRU)",
    f2_desc: "支持完整随时间反向传播 (BPTT)，保留价格序列记忆，直接在 MQL5 内部处理历史 K 线特征。",
    f3_title: "一维时间序列卷积 (Conv1D)",
    f3_desc: "利用一维卷积核与最大池化层，在滑动时间窗口上自动提取高阶特征模式。",
    f4_title: "推理引擎 (~1.8 微秒)",
    f4_desc: "专属 CInferenceEngine 冻结模型权重图，预分配内存，在 OnTick() 内部实现无垃圾回收延迟的极速预测。",
    f5_title: "多分类与精确雅可比 Softmax",
    f5_desc: "提供精确雅可比矩阵 CSoftmaxLayer 和 CCategoricalCrossEntropy，实现稳定可靠的 Buy/Sell/Hold 三态分类。",
    f6_title: "净化时间序列交叉验证",
    f6_desc: "CPurgedKFold 具备净化与封禁窗口，彻底消除交叉验证过程中的数据前瞻泄露与重叠样本偏差。",

    // Quick Start Section
    quickstart_title: "快速入门指南",
    quickstart_subtitle: "只需 4 个简单步骤即可部署您的第一个 AI EA 交易系统。",
    step1_title: "引入 ForgeAI 头文件",
    step1_desc: "下载最新 release，将 ForgeAI/ 文件夹复制到 MQL5/Include/ 目录下，在 EA 脚本顶部引入即可。",
    step2_title: "归一化市场特征数据",
    step2_desc: "使用 CMinMaxNormalizer 或 CZScoreNormalizer 缩放技术指标与价格特征，确保网络稳定收敛。",
    step3_title: "定义并训练网络架构",
    step3_desc: "自由组合 LSTM、GRU、Conv1D 或 Dense 层，使用 Adam/AdamW 编译器，并在 MQL5 矩阵上直接拟合训练。",
    step4_title: "在 OnTick() 中实时推理",
    step4_desc: "将训练好的模型冻结至 CInferenceEngine，实现在线交易中约 1.8 微秒级别的实时 Tick 信号预测。",

    // Interactive Model Builder
    builder_title: "交互式模型构建器",
    builder_subtitle: "可视化设计您的神经网络架构，并实时生成生产级 MQL5 代码。",
    lbl_input_size: "输入向量维度 (特征数)",
    lbl_optimizer: "优化器",
    lbl_lr: "学习率 (Learning Rate)",
    lbl_loss: "损失函数",
    btn_reset: "重置架构",
    graph_header: "网络结构拓扑图",
    code_header: "生成的 MQL5 代码",
    btn_copy_code: "复制代码",

    // API Reference
    api_title: "API 参考文档",
    api_subtitle: "ForgeAI v0.5.0 所有核心类与模块的完整参考手册。",
    search_placeholder: "搜索 API 类名或方法 (例如 CLSTMLayer, CModel, CSoftmaxLayer)...",
    cat_all: "全部模块",
    cat_models: "模型容器",
    cat_layers: "网络层",
    cat_inference: "推理引擎",
    cat_optimizers: "优化器",
    cat_feedback: "在线机器学习",
    cat_utils: "数据与工具",

    // Showcase
    examples_title: "生产级 EA 实例",
    examples_subtitle: "仓库中包含的基于 ForgeAI 构建的真实量化 EA 交易系统。",
    ea1_desc: "生产级多分类 (买入/卖出/观望) EA，融合 CLSTMLayer、CSoftmaxLayer、CCategoricalCrossEntropy 与 CInferenceEngine。",
    ea2_desc: "黄金 (XAUUSD) EA，集成 CAutoFeedback 与 CReplayBuffer，可在平仓后在线实时更新模型权重。",
    ea3_desc: "高级神经 EA，结合支撑/阻力流动性区域识别与高维特征重要性向量验证。",

    // FAQ
    faq_title: "常见问题解答",
    faq_subtitle: "关于 ForgeAI 框架及其在 MetaTrader 5 中实现的常见疑问。",
    q1: "ForgeAI 需要 Python 或外部 DLL 依赖吗？",
    a1: "不需要！ForgeAI 100% 由原生 MQL5 编写，利用 MT5 高性能矩阵与向量运算库，无需 Python、DLL 或外部 Web API，完全杜绝进程间延迟与安全风险。",
    q2: "ForgeAI 支持循环层 (LSTM/GRU) 和 Conv1D 卷积吗？",
    a2: "支持！在 v0.5.0 版本中，ForgeAI 提供原生 CLSTMLayer 与 CGRULayer（含完整 BPTT），以及一维时间序列卷积 (CConv1DLayer) 与最大池化层。",
    q3: "OnTick() 内部的推理速度有多快？",
    a3: "通过 CInferenceEngine，模型权重图会被冻结且内存预先分配，前向预测仅需约 1.8 微秒 (0.0ms 延迟)，非常适合高频 Tick 交易。",

    // Footer
    footer_desc: "专为 MQL5 与 MetaTrader 5 打造的原生高性能深度学习框架。",
    col_nav: "导航",
    col_resources: "资源",
    col_ecosystem: "生态系统",
    copyright: "© 2026 ForgeAI 贡献者。遵循 MIT 开源协议。"
  },

  de: {
    // Navigation
    nav_features: "Funktionen",
    nav_quickstart: "Schnellstart",
    nav_builder: "Modell-Builder",
    nav_api: "API Docs",
    nav_examples: "Beispiele",
    nav_faq: "FAQ",

    // Hero Section
    hero_badge: "Audit Verifiziert v0.5.0: 246/246 Automatisierte Tests bestanden (0 Fehler)",
    hero_title_1: "Schmiede Intelligente Strategien",
    hero_title_2: "Mit Null Latenz.",
    hero_subtitle: "Bauen, trainieren und deployen Sie LSTM-, GRU-, Conv1D- und Multi-Class-Neuronale Netze direkt in MetaTrader 5. Keine externen Python-Skripte, keine DLLs, kein Prozesskommunikations-Overhead — reine native MQL5-Performance.",
    btn_get_started: "Jetzt Starten",
    btn_model_builder: "Modell-Builder",

    // Hero Stats
    stat_latency_lbl: "CInferenceEngine Tick-Latenz",
    stat_layers_lbl: "Vollständiger BPTT Sequenzspeicher",
    stat_multiclass_lbl: "KAUFEN / VERKAUFEN / HALTEN Köpfe",
    stat_purged_lbl: "CPurgedKFold Leckfreier Split",

    // Hero Code Tabs
    tab_build: "1. LSTM & Softmax erstellen",
    tab_ontick: "2. Null-Latenz OnTick",
    tab_dag: "3. Funktionale DAG API",
    copy_btn: "Kopieren",
    copied_btn: "Kopiert!",

    // Features Section
    features_title: "Entwickelt Für Quants & Trader",
    features_subtitle: "Alles, was Sie benötigen, um professionelle KI-Tradingsysteme in MetaTrader 5 zu bauen.",
    f1_title: "Native MQL5 Ausführung",
    f1_desc: "Läuft 100% nativ in MQL5 mit optimierten Matrix-Primitiven. Eliminiert Latenz, DLL-Abhängigkeiten und externe Server-Setups.",
    f2_title: "Rekurrente Schichten (LSTM & GRU)",
    f2_desc: "Vollständiges Backpropagation Through Time (BPTT) für Sequenzspeicher direkt in MQL5.",
    f3_title: "1D Temporale Faltung (Conv1D)",
    f3_desc: "Extrahieren Sie Merkmalstmuster über gleitende Zeitfenster mit 1D-Faltungskernen und Max-Pooling-Schichten.",
    f4_title: "Inferenz-Engine (~1.8 µs)",
    f4_desc: "Die dedizierte CInferenceEngine friert Modellgewichte für latenzfreie Tick-Verarbeitung in OnTick() ein.",
    f5_title: "Multi-Class & Softmax Jacobi",
    f5_desc: "Exakte Jacobi-Matrix CSoftmaxLayer und CCategoricalCrossEntropy für zuverlässige 3-Zustands-Klassifikation.",
    f6_title: "Bereinigte Zeitreihen-Kreuzvalidierung",
    f6_desc: "CPurgedKFold verhindert Look-Ahead-Lecks und Stichprobenverzerrungen während der Modellvalidierung.",

    // Quick Start Section
    quickstart_title: "Schnellstart-Anleitung",
    quickstart_subtitle: "Deployen Sie Ihren ersten KI Expert Advisor in 4 einfachen Schritten.",
    step1_title: "ForgeAI Header Einbinden",
    step1_desc: "Laden Sie das neueste Release herunter und kopieren Sie den ForgeAI/-Ordner nach MQL5/Include/.",
    step2_title: "Marktdaten Normalisieren",
    step2_desc: "Skalieren Sie Indikatoren oder Price-Action-Features mit CMinMaxNormalizer oder CZScoreNormalizer.",
    step3_title: "Architektur Definieren & Trainieren",
    step3_desc: "Bauen Sie ein sequentielles Modell mit LSTM-, GRU-, Conv1D- oder Dense-Schichten und trainieren Sie mit MQL5-Matrizen.",
    step4_title: "Live in OnTick() Ausführen",
    step4_desc: "Frieren Sie Ihr Modell in der CInferenceEngine für Echtzeit-Signals mit ~1.8 µs Latenz ein.",

    // Interactive Model Builder
    builder_title: "Interaktiver Modell-Builder",
    builder_subtitle: "Entwerfen Sie Ihre Netzarchitektur visuell und generieren Sie MQL5-Code in Echtzeit.",
    lbl_input_size: "Eingabe-Vektorgröße (Features)",
    lbl_optimizer: "Optimierer",
    lbl_lr: "Lernrate (LR)",
    lbl_loss: "Verlustfunktion",
    btn_reset: "Zurücksetzen",
    graph_header: "Visueller Netzwerk-Graph",
    code_header: "Generierter MQL5-Code",
    btn_copy_code: "Code Kopieren",

    // API Reference
    api_title: "API Dokumentation",
    api_subtitle: "Vollständiges Referenzhandbuch für alle Kernklassen in ForgeAI v0.5.0.",
    search_placeholder: "API-Klassen oder Methoden suchen (z. B. CLSTMLayer, CModel)...",
    cat_all: "Alle Module",
    cat_models: "Modelle",
    cat_layers: "Schichten",
    cat_inference: "Inferenz",
    cat_optimizers: "Optimierer",
    cat_feedback: "Online ML",
    cat_utils: "Utils & Daten",

    // Showcase
    examples_title: "Produktions-EAs im Überblick",
    examples_subtitle: "Reale Expert Advisor mit ForgeAI direkt im Repository enthalten.",
    ea1_desc: "Produktions-Multi-Class-EA (KAUFEN / VERKAUFEN / HALTEN) mit CLSTMLayer, CSoftmaxLayer und CInferenceEngine.",
    ea2_desc: "XAUUSD (Gold) EA mit CAutoFeedback und CReplayBuffer für kontinuierliche Gewichtsanpassung nach geschlossenen Trades.",
    ea3_desc: "Fortgeschrittener neuronaler EA mit Unterstützung/Widerstand-Liquiditätszonenerkennung und Feature-Importance-Validierung.",

    // FAQ
    faq_title: "Häufig Gestellte Fragen",
    faq_subtitle: "Häufige Fragen zum ForgeAI Framework und der Implementierung in MetaTrader 5.",
    q1: "Benötigt ForgeAI Python oder externe DLL-Abhängigkeiten?",
    a1: "Nein! ForgeAI ist zu 100% in nativem MQL5 geschrieben. Es benötigt kein Python, keine DLLs und keine externen Web-APIs.",
    q2: "Unterstützt ForgeAI rekurrente Schichten (LSTM/GRU) und Conv1D?",
    a2: "Ja! In v0.5.0 bietet ForgeAI native CLSTMLayer und CGRULayer mit vollständigem BPTT sowie 1D-Faltung.",
    q3: "Wie schnell ist die Inferenz in OnTick()?",
    a3: "Mit CInferenceEngine läuft die Vorwärtsprediktion in ~1.8 Mikrosekunden pro Tick (0.0ms Verzögerung).",

    // Footer
    footer_desc: "Natives High-Performance Deep Learning Framework für MQL5 & MetaTrader 5.",
    col_nav: "Navigation",
    col_resources: "Ressourcen",
    col_ecosystem: "Ökosystem",
    copyright: "© 2026 ForgeAI Entwickler. Veröffentlicht unter der MIT-Lizenz."
  }
};
