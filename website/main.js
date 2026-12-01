import './style.css';
import { translations } from './i18n.js';

// ------------------------------------------------------------------
// 0. Internationalization (i18n) Engine with Auto Detection
// ------------------------------------------------------------------
function detectDefaultLanguage() {
  const saved = localStorage.getItem('forgeai_lang');
  if (saved && translations[saved]) {
    return saved;
  }

  const navLangs = navigator.languages || [navigator.language || navigator.userLanguage || 'en'];
  for (const langTag of navLangs) {
    if (!langTag) continue;
    const code = langTag.toLowerCase().slice(0, 2);
    if (translations[code]) {
      return code;
    }
  }

  return 'en';
}

let currentLang = detectDefaultLanguage();

function setLanguage(lang) {
  if (!translations[lang]) return;
  currentLang = lang;
  localStorage.setItem('forgeai_lang', lang);

  document.documentElement.lang = lang;

  const langSelect = document.getElementById('lang-select');
  if (langSelect && langSelect.value !== lang) {
    langSelect.value = lang;
  }

  // Update text with innerHTML to preserve code tags (<code>, <strong>, etc.)
  document.querySelectorAll('[data-i18n]').forEach(el => {
    const key = el.getAttribute('data-i18n');
    if (translations[lang] && translations[lang][key]) {
      el.innerHTML = translations[lang][key];
    }
  });

  document.querySelectorAll('[data-i18n-placeholder]').forEach(el => {
    const key = el.getAttribute('data-i18n-placeholder');
    if (translations[lang] && translations[lang][key]) {
      el.placeholder = translations[lang][key];
    }
  });

  updateHeroCodeComments(lang);
  updateBuilder();
}

function updateHeroCodeComments(lang) {
  const heroComments = {
    en: {
      c1: "// 1. Build Multi-Class LSTM Architecture",
      c2: "// 2. Compile with Adam, Categorical Cross Entropy & Accuracy",
      c3: "// 10 timesteps x 4 features",
      c4: "// 3. Train without temporal look-ahead leakage",
      c5: "// Freeze model for ultra-fast tick prediction (~1.8 µs latency)",
      c6: "// Functional Multi-Input DAG Model"
    },
    es: {
      c1: "// 1. Construir Arquitectura LSTM Multiclase",
      c2: "// 2. Compilar con Adam, Categorical Cross Entropy y Accuracy",
      c3: "// 10 pasos de tiempo x 4 características",
      c4: "// 3. Entrenar sin fugas temporales de anticipación",
      c5: "// Congelar modelo para predicción de tick ultrarrápida (~1.8 µs de latencia)",
      c6: "// Modelo Funcional DAG de Múltiples Entradas"
    },
    pt: {
      c1: "// 1. Construir Arquitetura LSTM Multiclasse",
      c2: "// 2. Compilar com Adam, Categorical Cross Entropy e Acurácia",
      c3: "// 10 passos de tempo x 4 recursos",
      c4: "// 3. Treinar sem vazamentos temporais de antecipação",
      c5: "// Congelar modelo para predição ultrarrápida por tick (~1.8 µs de latência)",
      c6: "// Modelo Funcional DAG de Múltiplas Entradas"
    },
    ru: {
      c1: "// 1. Сборка архитектуры мультиклассовой LSTM",
      c2: "// 2. Компиляция с Adam, Categorical Cross Entropy и Accuracy",
      c3: "// 10 шагов во времени x 4 фактора",
      c4: "// 3. Обучение без заглядывания в будущее",
      c5: "// Заморозка модели для сверхбыстрого инференса (~1.8 мкс задержка)",
      c6: "// Функциональная модель DAG с несколькими входами"
    },
    zh: {
      c1: "// 1. 构建多分类 LSTM 神经网络架构",
      c2: "// 2. 配置 Adam 优化器、交叉熵损失函数与准确率评估",
      c3: "// 10 个时间步长 x 4 特征维度",
      c4: "// 3. 无时间序列前瞻泄露训练",
      c5: "// 冻结模型图以在 OnTick 中实现极速 Tick 预测 (~1.8 µs 延迟)",
      c6: "// 函数式多输入 DAG 图结构模型"
    },
    de: {
      c1: "// 1. Multi-Class LSTM-Architektur bauen",
      c2: "// 2. Mit Adam, Categorical Cross Entropy & Accuracy kompilieren",
      c3: "// 10 Zeitschritte x 4 Features",
      c4: "// 3. Trainieren ohne temporale Look-Ahead-Lecks",
      c5: "// Modell einfrieren für ultraschnelle Tick-Vorhersage (~1.8 µs Latenz)",
      c6: "// Funktionales Multi-Input DAG-Modell"
    }
  };

  const cmts = heroComments[lang] || heroComments['en'];
  for (let i = 1; i <= 6; i++) {
    const el = document.getElementById(`hero-code-cmt-${i}`);
    if (el && cmts[`c${i}`]) {
      el.textContent = cmts[`c${i}`];
    }
  }
}

const langSelect = document.getElementById('lang-select');
if (langSelect) {
  langSelect.value = currentLang;
  langSelect.addEventListener('change', (e) => {
    setLanguage(e.target.value);
  });
}

// ------------------------------------------------------------------
// 1. Reveal Animations & Observer
// ------------------------------------------------------------------
const observerOptions = {
  threshold: 0.1,
  rootMargin: '0px 0px -40px 0px'
};

const observer = new IntersectionObserver((entries) => {
  entries.forEach(entry => {
    if (entry.isIntersecting) {
      entry.target.classList.add('active');
    }
  });
}, observerOptions);

document.querySelectorAll('.reveal').forEach(el => observer.observe(el));

// ------------------------------------------------------------------
// 2. Navigation & Mobile Menu
// ------------------------------------------------------------------
const mobileToggle = document.getElementById('mobile-toggle');
const navMenu = document.getElementById('nav-menu');

if (mobileToggle && navMenu) {
  mobileToggle.addEventListener('click', () => {
    navMenu.classList.toggle('active');
  });

  document.querySelectorAll('.nav-link').forEach(link => {
    link.addEventListener('click', () => {
      navMenu.classList.remove('active');
    });
  });
}

// Navbar scroll backdrop intensity
window.addEventListener('scroll', () => {
  const navbar = document.getElementById('navbar');
  if (navbar) {
    if (window.scrollY > 40) {
      navbar.style.background = 'rgba(5, 6, 8, 0.92)';
      navbar.style.boxShadow = '0 10px 30px rgba(0,0,0,0.5)';
    } else {
      navbar.style.background = 'rgba(5, 6, 8, 0.75)';
      navbar.style.boxShadow = 'none';
    }
  }
});

// ------------------------------------------------------------------
// 3. Hero Code Tabs & Copy Button
// ------------------------------------------------------------------
const codeTabs = document.querySelectorAll('.code-tab');
const codeBlocks = document.querySelectorAll('.code-block');
const copyBtn = document.getElementById('copy-btn');

codeTabs.forEach(tab => {
  tab.addEventListener('click', () => {
    const targetTab = tab.getAttribute('data-tab');

    codeTabs.forEach(t => t.classList.remove('active'));
    codeBlocks.forEach(b => b.classList.remove('active'));

    tab.classList.add('active');
    const activeBlock = document.getElementById(targetTab);
    if (activeBlock) activeBlock.classList.add('active');
  });
});

if (copyBtn) {
  copyBtn.addEventListener('click', () => {
    const activeBlock = document.querySelector('.code-block.active');
    if (activeBlock) {
      const textToCopy = activeBlock.innerText;
      navigator.clipboard.writeText(textToCopy).then(() => {
        const originalText = translations[currentLang]?.copied_btn || 'Copied!';
        copyBtn.innerText = originalText;
        copyBtn.style.color = '#00d2ff';
        copyBtn.style.borderColor = '#00d2ff';
        setTimeout(() => {
          copyBtn.innerText = translations[currentLang]?.copy_btn || 'Copy';
          copyBtn.style.color = '';
          copyBtn.style.borderColor = '';
        }, 2000);
      });
    }
  });
}

// ------------------------------------------------------------------
// 4. Feature Cards Spotlight Glow Effect
// ------------------------------------------------------------------
document.querySelectorAll('.feature-card, .example-card, .api-card').forEach(card => {
  card.addEventListener('mousemove', (e) => {
    const rect = card.getBoundingClientRect();
    const x = e.clientX - rect.left;
    const y = e.clientY - rect.top;

    card.style.background = `
      radial-gradient(
        circle at ${x}px ${y}px, 
        rgba(0, 210, 255, 0.08) 0%, 
        rgba(15, 20, 32, 0.65) 100%
      )
    `;
  });

  card.addEventListener('mouseleave', () => {
    card.style.background = 'var(--surface-color)';
  });
});

// ------------------------------------------------------------------
// 5. Interactive Neural Model Builder (Playground - ForgeAI v0.5.0)
// ------------------------------------------------------------------
let layersState = [
  { id: 1, type: 'lstm', units: 16, timesteps: 10, features: 4 },
  { id: 2, type: 'dense', units: 16, activation: 'relu' },
  { id: 3, type: 'dense', units: 3, activation: 'linear' },
  { id: 4, type: 'softmax' }
];

let layerIdCounter = 5;

const inputSizeEl = document.getElementById('input-size');
const optimizerSelect = document.getElementById('optimizer-select');
const lrInput = document.getElementById('lr-input');
const lossSelect = document.getElementById('loss-select');

const addLstmBtn = document.getElementById('add-lstm-btn');
const addGruBtn = document.getElementById('add-gru-btn');
const addConvBtn = document.getElementById('add-conv-btn');
const addDenseBtn = document.getElementById('add-dense-btn');
const addDropoutBtn = document.getElementById('add-dropout-btn');
const addSoftmaxBtn = document.getElementById('add-softmax-btn');
const resetBuilderBtn = document.getElementById('reset-builder-btn');
const layersStackEl = document.getElementById('layers-stack');
const builderCodeEl = document.getElementById('builder-code-text');
const copyBuilderCodeBtn = document.getElementById('copy-builder-code');
const networkCanvas = document.getElementById('network-canvas');

function updateBuilder() {
  renderLayersStack();
  generateMQL5Code();
  renderNetworkSVG();
}

function renderLayersStack() {
  if (!layersStackEl) return;
  layersStackEl.innerHTML = '';

  layersState.forEach((layer) => {
    const item = document.createElement('div');
    item.className = 'stack-item';

    if (layer.type === 'lstm') {
      item.innerHTML = `
        <div class="stack-item-info">
          <span class="stack-badge dense" style="background:#8a2be2;">LSTM</span>
          <span>Units: <strong>${layer.units}</strong> | SeqLen: <strong>${layer.timesteps}</strong></span>
        </div>
        <button class="stack-item-remove" data-id="${layer.id}">&times;</button>
      `;
    } else if (layer.type === 'gru') {
      item.innerHTML = `
        <div class="stack-item-info">
          <span class="stack-badge dense" style="background:#6a0dad;">GRU</span>
          <span>Units: <strong>${layer.units}</strong> | SeqLen: <strong>${layer.timesteps}</strong></span>
        </div>
        <button class="stack-item-remove" data-id="${layer.id}">&times;</button>
      `;
    } else if (layer.type === 'conv1d') {
      item.innerHTML = `
        <div class="stack-item-info">
          <span class="stack-badge dense" style="background:#ff8c00;">Conv1D</span>
          <span>Filters: <strong>${layer.filters}</strong> | Kernel: <strong>${layer.kernel}</strong></span>
        </div>
        <button class="stack-item-remove" data-id="${layer.id}">&times;</button>
      `;
    } else if (layer.type === 'dense') {
      item.innerHTML = `
        <div class="stack-item-info">
          <span class="stack-badge dense">Dense</span>
          <span>Units: <strong>${layer.units}</strong> | Act: <strong>${layer.activation}</strong></span>
        </div>
        <button class="stack-item-remove" data-id="${layer.id}">&times;</button>
      `;
    } else if (layer.type === 'softmax') {
      item.innerHTML = `
        <div class="stack-item-info">
          <span class="stack-badge dense" style="background:#00e676; color:#000;">Softmax</span>
          <span>Full Jacobian Output Head</span>
        </div>
        <button class="stack-item-remove" data-id="${layer.id}">&times;</button>
      `;
    } else {
      item.innerHTML = `
        <div class="stack-item-info">
          <span class="stack-badge dropout">Dropout</span>
          <span>Rate: <strong>${layer.rate}</strong></span>
        </div>
        <button class="stack-item-remove" data-id="${layer.id}">&times;</button>
      `;
    }

    layersStackEl.appendChild(item);
  });

  document.querySelectorAll('.stack-item-remove').forEach(btn => {
    btn.addEventListener('click', () => {
      const id = parseInt(btn.getAttribute('data-id'));
      layersState = layersState.filter(l => l.id !== id);
      updateBuilder();
    });
  });
}

function generateMQL5Code() {
  if (!builderCodeEl) return;

  const inputSize = inputSizeEl ? inputSizeEl.value : 40;
  const optName = optimizerSelect ? optimizerSelect.value : 'CAdam';
  const lr = lrInput ? lrInput.value : '0.005';
  const lossName = lossSelect ? lossSelect.value : 'CCategoricalCrossEntropy';

  const commentsMap = {
    en: {
      arch: "// ForgeAI v0.5.0 Model Architecture",
      compile: "// Compile Model with Optimizer and Loss",
      freeze: "// Freeze into CInferenceEngine for Zero-Allocation OnTick Inference",
      out: "// Output: BUY, SELL, HOLD"
    },
    es: {
      arch: "// Arquitectura de Modelo ForgeAI v0.5.0",
      compile: "// Compilar Modelo con Optimizador y Pérdida",
      freeze: "// Congelar en CInferenceEngine para Inferencia OnTick sin Asignación",
      out: "// Salida: COMPRA, VENTA, ESPERA"
    },
    pt: {
      arch: "// Arquitetura do Modelo ForgeAI v0.5.0",
      compile: "// Compilar Modelo com Otimizador e Perda",
      freeze: "// Congelar no CInferenceEngine para Inferência OnTick sem Latência",
      out: "// Saída: COMPRA, VENDA, AGUARDAR"
    },
    ru: {
      arch: "// Архитектура модели ForgeAI v0.5.0",
      compile: "// Компиляция модели с оптимизатором и функцией потерь",
      freeze: "// Заморозка в CInferenceEngine для инференса в OnTick без задержек",
      out: "// Выход: ПОКУПКА, ПРОДАЖА, УДЕРЖАНИЕ"
    },
    zh: {
      arch: "// ForgeAI v0.5.0 模型架构",
      compile: "// 编译模型（配置优化器与损失函数）",
      freeze: "// 冻结至 CInferenceEngine 以在 OnTick 中实现无内存分配开销预测",
      out: "// 输出：买入、卖出、观望"
    },
    de: {
      arch: "// ForgeAI v0.5.0 Modellarchitektur",
      compile: "// Modell mit Optimierer und Verlustfunktion kompilieren",
      freeze: "// In CInferenceEngine einfrieren für latenzfreie OnTick-Inferenz",
      out: "// Ausgabe: KAUFEN, VERKAUFEN, HALTEN"
    }
  };

  const cmts = commentsMap[currentLang] || commentsMap['en'];

  let code = `#include <ForgeAI/ForgeAI.mqh>\n\n`;
  code += `${cmts.arch}\n`;
  code += `CSequential *model = new CSequential();\n\n`;

  layersState.forEach((layer) => {
    if (layer.type === 'lstm') {
      code += `model.Add(new CLSTMLayer(${layer.units}, ${layer.timesteps}, ${layer.features}, false, INIT_GLOROT_UNIFORM, "lstm"));\n`;
    } else if (layer.type === 'gru') {
      code += `model.Add(new CGRULayer(${layer.units}, ${layer.timesteps}, ${layer.features}, false, INIT_GLOROT_UNIFORM, "gru"));\n`;
    } else if (layer.type === 'conv1d') {
      code += `model.Add(new CConv1DLayer(${layer.filters}, ${layer.kernel}, 1, false, AF_RELU));\n`;
    } else if (layer.type === 'dense') {
      const actEnum = layer.activation === 'relu' ? 'AF_RELU' : (layer.activation === 'sigmoid' ? 'AF_SIGMOID' : 'AF_LINEAR');
      code += `model.Add(new CDenseLayer(${layer.units}, ${actEnum}, INIT_GLOROT_UNIFORM));\n`;
    } else if (layer.type === 'softmax') {
      code += `model.Add(new CSoftmaxLayer("softmax_head"));\n`;
    } else if (layer.type === 'dropout') {
      code += `model.Add(new CDropoutLayer(${layer.rate}));\n`;
    }
  });

  code += `\n${cmts.compile}\n`;
  code += `model.Compile(new ${optName}(${lr}), new ${lossName}(), new CCategoricalAccuracy());\n`;
  code += `model.Build(${inputSize});\n\n`;
  code += `${cmts.freeze}\n`;
  code += `CInferenceEngine engine;\n`;
  code += `engine.Freeze(model);\n\n`;
  code += `vector probs;\n`;
  code += `engine.PredictFastVector(liveInputVector, probs); ${cmts.out}`;

  builderCodeEl.innerText = code;
}

function renderNetworkSVG() {
  if (!networkCanvas) return;
  networkCanvas.innerHTML = '';

  const width = networkCanvas.clientWidth || 600;
  const height = 200;

  const layerColumns = [{ name: 'Input', count: 5 }];

  layersState.forEach((l, idx) => {
    if (l.type === 'dense' || l.type === 'lstm' || l.type === 'gru') {
      layerColumns.push({ name: `L${idx+1}`, count: Math.min(l.units || 4, 5) });
    } else if (l.type === 'softmax') {
      layerColumns.push({ name: 'Softmax', count: 3 });
    }
  });

  const numCols = layerColumns.length;
  if (numCols <= 1) return;

  const colSpacing = width / (numCols + 1);
  const nodePositions = [];

  layerColumns.forEach((col, cIdx) => {
    const x = colSpacing * (cIdx + 1);
    const nNodes = col.count;
    const rowSpacing = height / (nNodes + 1);

    const colNodes = [];
    for (let i = 0; i < nNodes; i++) {
      const y = rowSpacing * (i + 1);
      colNodes.push({ x, y });
    }
    nodePositions.push(colNodes);
  });

  for (let c = 0; c < nodePositions.length - 1; c++) {
    const currentCol = nodePositions[c];
    const nextCol = nodePositions[c + 1];

    currentCol.forEach(n1 => {
      nextCol.forEach(n2 => {
        const line = document.createElementNS('http://www.w3.org/2000/svg', 'line');
        line.setAttribute('x1', n1.x);
        line.setAttribute('y1', n1.y);
        line.setAttribute('x2', n2.x);
        line.setAttribute('y2', n2.y);
        line.setAttribute('stroke', 'rgba(0, 210, 255, 0.15)');
        line.setAttribute('stroke-width', '1');
        networkCanvas.appendChild(line);
      });
    });
  }

  nodePositions.forEach((colNodes, cIdx) => {
    colNodes.forEach(n => {
      const circle = document.createElementNS('http://www.w3.org/2000/svg', 'circle');
      circle.setAttribute('cx', n.x);
      circle.setAttribute('cy', n.y);
      circle.setAttribute('r', '6');
      circle.setAttribute('fill', cIdx === 0 ? '#3a7bd5' : (cIdx === nodePositions.length - 1 ? '#00e676' : '#00d2ff'));
      circle.setAttribute('stroke', '#fff');
      circle.setAttribute('stroke-width', '1.5');
      networkCanvas.appendChild(circle);
    });
  });
}

// Event Listeners for Builder
if (addLstmBtn) {
  addLstmBtn.addEventListener('click', () => {
    layersState.push({ id: layerIdCounter++, type: 'lstm', units: 16, timesteps: 10, features: 4 });
    updateBuilder();
  });
}

if (addGruBtn) {
  addGruBtn.addEventListener('click', () => {
    layersState.push({ id: layerIdCounter++, type: 'gru', units: 16, timesteps: 10, features: 4 });
    updateBuilder();
  });
}

if (addConvBtn) {
  addConvBtn.addEventListener('click', () => {
    layersState.push({ id: layerIdCounter++, type: 'conv1d', filters: 8, kernel: 3 });
    updateBuilder();
  });
}

if (addDenseBtn) {
  addDenseBtn.addEventListener('click', () => {
    layersState.push({ id: layerIdCounter++, type: 'dense', units: 16, activation: 'relu' });
    updateBuilder();
  });
}

if (addDropoutBtn) {
  addDropoutBtn.addEventListener('click', () => {
    layersState.push({ id: layerIdCounter++, type: 'dropout', rate: 0.2 });
    updateBuilder();
  });
}

if (addSoftmaxBtn) {
  addSoftmaxBtn.addEventListener('click', () => {
    layersState.push({ id: layerIdCounter++, type: 'softmax' });
    updateBuilder();
  });
}

if (resetBuilderBtn) {
  resetBuilderBtn.addEventListener('click', () => {
    layersState = [
      { id: 1, type: 'lstm', units: 16, timesteps: 10, features: 4 },
      { id: 2, type: 'dense', units: 16, activation: 'relu' },
      { id: 3, type: 'dense', units: 3, activation: 'linear' },
      { id: 4, type: 'softmax' }
    ];
    updateBuilder();
  });
}

[inputSizeEl, optimizerSelect, lrInput, lossSelect].forEach(el => {
  if (el) el.addEventListener('change', updateBuilder);
});

if (copyBuilderCodeBtn && builderCodeEl) {
  copyBuilderCodeBtn.addEventListener('click', () => {
    navigator.clipboard.writeText(builderCodeEl.innerText).then(() => {
      const originalText = translations[currentLang]?.copied_btn || 'Copied!';
      copyBuilderCodeBtn.innerText = originalText;
      setTimeout(() => {
        copyBuilderCodeBtn.innerText = translations[currentLang]?.btn_copy_code || 'Copy Code';
      }, 2000);
    });
  });
}

updateBuilder();

// ------------------------------------------------------------------
// 6. API Documentation Search & Category Filter
// ------------------------------------------------------------------
const apiSearchInput = document.getElementById('api-search-input');
const apiTabs = document.querySelectorAll('.api-tab');
const apiCards = document.querySelectorAll('.api-card');

function filterAPICards() {
  const searchTerm = apiSearchInput ? apiSearchInput.value.toLowerCase().trim() : '';
  const activeTab = document.querySelector('.api-tab.active');
  const cat = activeTab ? activeTab.getAttribute('data-api-cat') : 'all';

  apiCards.forEach(card => {
    const cardCat = card.getAttribute('data-cat');
    const textContent = card.innerText.toLowerCase();

    const matchesCat = (cat === 'all' || cardCat === cat);
    const matchesSearch = textContent.includes(searchTerm);

    if (matchesCat && matchesSearch) {
      card.style.display = 'block';
    } else {
      card.style.display = 'none';
    }
  });
}

if (apiSearchInput) apiSearchInput.addEventListener('input', filterAPICards);

apiTabs.forEach(tab => {
  tab.addEventListener('click', () => {
    apiTabs.forEach(t => t.classList.remove('active'));
    tab.classList.add('active');
    filterAPICards();
  });
});

// ------------------------------------------------------------------
// 7. FAQ Accordion Toggling
// ------------------------------------------------------------------
document.querySelectorAll('.faq-item').forEach(item => {
  const question = item.querySelector('.faq-question');
  if (question) {
    question.addEventListener('click', () => {
      const isActive = item.classList.contains('active');
      document.querySelectorAll('.faq-item').forEach(i => i.classList.remove('active'));
      if (!isActive) {
        item.classList.add('active');
      }
    });
  }
});

// Initialize Language on startup
setLanguage(currentLang);

console.log('ForgeAI v0.5.0 SaaS Production Website Initialized with Auto i18n support.');
