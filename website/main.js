import './style.css';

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
        copyBtn.innerText = 'Copied!';
        copyBtn.style.color = '#00d2ff';
        copyBtn.style.borderColor = '#00d2ff';
        setTimeout(() => {
          copyBtn.innerText = 'Copy';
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

  let code = `#include <ForgeAI/ForgeAI.mqh>\n\n`;
  code += `// ForgeAI v0.5.0 Model Architecture\n`;
  code += `CSequential *model = new CSequential();\n\n`;

  layersState.forEach((layer) => {
    if (layer.type === 'lstm') {
      code += `model.Add(new CLSTMLayer(${layer.units}, ${layer.timesteps}, ${layer.features}, false, INIT_GLOROT_UNIFORM, "lstm"));\n`;
    } else if (layer.type === 'gru') {
      code += `model.Add(new CGRULayer(${layer.units}, ${layer.timesteps}, ${layer.features}, false, INIT_GLOROT_UNIFORM, "gru"));\n`;
    } else if (layer.type === 'conv1d') {
      code += `model.Add(new CConv1DLayer(${layer.filters}, ${layer.kernel}, 1, false, ACTIVATION_RELU));\n`;
    } else if (layer.type === 'dense') {
      const actEnum = layer.activation === 'relu' ? 'AF_RELU' : (layer.activation === 'sigmoid' ? 'AF_SIGMOID' : 'AF_LINEAR');
      code += `model.Add(new CDenseLayer(${layer.units}, ${actEnum}, INIT_GLOROT_UNIFORM));\n`;
    } else if (layer.type === 'softmax') {
      code += `model.Add(new CSoftmaxLayer("softmax_head"));\n`;
    } else if (layer.type === 'dropout') {
      code += `model.Add(new CDropoutLayer(${layer.rate}));\n`;
    }
  });

  code += `\n// Compile Model with Optimizer and Loss\n`;
  code += `model.Compile(new ${optName}(${lr}), new ${lossName}(), new CCategoricalAccuracy());\n`;
  code += `model.Build(${inputSize});\n\n`;
  code += `// Freeze into CInferenceEngine for Zero-Allocation OnTick Inference\n`;
  code += `CInferenceEngine engine;\n`;
  code += `engine.Freeze(model);\n\n`;
  code += `vector probs;\n`;
  code += `engine.PredictFastVector(liveInputVector, probs); // Output: BUY, SELL, HOLD`;

  builderCodeEl.innerText = code;
}

function renderNetworkSVG() {
  if (!networkCanvas) return;
  networkCanvas.innerHTML = '';

  const width = networkCanvas.clientWidth || 600;
  const height = 200;

  const inputSize = parseInt(inputSizeEl ? inputSizeEl.value : 40);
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
      copyBuilderCodeBtn.innerText = 'Copied!';
      setTimeout(() => { copyBuilderCodeBtn.innerText = 'Copy Code'; }, 2000);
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

console.log('ForgeAI v0.5.0 SaaS Production Website Initialized.');
