//+------------------------------------------------------------------+
//|  GRULayer.mqh — Gated Recurrent Unit (GRU) Recurrent Layer       |
//|  ForgeAI Deep Learning Framework v0.5.0                           |
//+------------------------------------------------------------------+
#ifndef FORGEAI_GRULAYER_MQH
#define FORGEAI_GRULAYER_MQH
#include "BaseLayer.mqh"
#include "../core/Activations.mqh"
#include "../core/Initializers.mqh"
#include "../core/Serialization.mqh"
#include "../core/MathOps.mqh"

class CGRULayer : public CBaseLayer {
private:
   int  m_units;          // Number of hidden GRU cells (H)
   int  m_timesteps;      // Sequence length (T)
   int  m_features;       // Features per timestep (F)
   int  m_inputSize;      // Total input vector size (T * F)
   bool m_returnSeq;      // Return full sequence (T * H) or last hidden state (H)
   ENUM_INITIALIZER m_initializer;

   bool m_warnedShape;
   bool m_warnedNonFinite;

   double Sigmoid(double x) const {
      if(x > 20.0) return 1.0;
      if(x < -20.0) return 0.0;
      return 1.0 / (1.0 + MathExp(-x));
   }

public:
   // Weights: stacked gate weights [W_r; W_z; W_h] of shape (3H, H + F)
   matrix m_W;
   vector m_b;       // Bias vector of shape (3H)
   matrix m_dW;
   vector m_db;

   // Optimizer states
   matrix m_mW, m_vW;
   vector m_mb, m_vb;

   // Cache matrices for BPTT
   matrix m_h;   // (T, H)
   matrix m_r;   // (T, H)
   matrix m_z_g; // (T, H) update gate
   matrix m_h_cand; // (T, H) candidate state
   matrix m_z_in; // (T, H + F) input [h_{t-1}, x_t]

   CGRULayer(int units, int timesteps=0, int features=0, bool returnSequences=false,
             ENUM_INITIALIZER init=INIT_GLOROT_UNIFORM, string name="gru")
      : CBaseLayer(name), m_units((units>0)?units:1), m_timesteps(timesteps),
        m_features(features), m_inputSize(0), m_returnSeq(returnSequences),
        m_initializer(init), m_warnedShape(false), m_warnedNonFinite(false) {}

   virtual void Build(int inputSize) {
      m_inputSize = (inputSize>0)?inputSize:1;
      if(m_features <= 0) m_features = 1;
      if(m_timesteps <= 0) m_timesteps = m_inputSize / m_features;
      if(m_timesteps <= 0) m_timesteps = 1;

      m_features = m_inputSize / m_timesteps;
      if(m_features <= 0) m_features = 1;

      int hf = m_units + m_features;
      int rows = 3 * m_units;

      InitWeights(m_W, hf, rows, m_initializer);
      m_b.Init((ulong)rows);
      m_b.Fill(0.0);

      m_dW.Init((ulong)rows, (ulong)hf); m_dW.Fill(0.0);
      m_db.Init((ulong)rows);           m_db.Fill(0.0);

      m_mW.Init((ulong)rows, (ulong)hf); m_mW.Fill(0.0);
      m_vW.Init((ulong)rows, (ulong)hf); m_vW.Fill(0.0);
      m_mb.Init((ulong)rows);           m_mb.Fill(0.0);
      m_vb.Init((ulong)rows);           m_vb.Fill(0.0);

      m_h.Init((ulong)m_timesteps, (ulong)m_units);
      m_r.Init((ulong)m_timesteps, (ulong)m_units);
      m_z_g.Init((ulong)m_timesteps, (ulong)m_units);
      m_h_cand.Init((ulong)m_timesteps, (ulong)m_units);
      m_z_in.Init((ulong)m_timesteps, (ulong)hf);

      m_warnedShape = false;
      m_warnedNonFinite = false;
      m_built = true;
   }

   virtual string Signature() const {
      return StringFormat("gru:%d:%d:%d:%d", m_units, m_timesteps, m_features, m_returnSeq?1:0);
   }

   virtual void Forward(const vector &in_data, vector &out_data, bool training=false) {
      if(!m_built || (int)in_data.Size() != m_inputSize) {
         if(!m_warnedShape) {
            PrintFormat("[ForgeAI] %s: entrada de %d valores, se esperaban %d. Salida a cero.",
                        m_name, (int)in_data.Size(), m_inputSize);
            m_warnedShape = true;
         }
         out_data.Init((ulong)OutputSize());
         out_data.Fill(0.0);
         return;
      }

      int H = m_units;
      int F = m_features;
      int T = m_timesteps;
      int HF = H + F;

      vector prev_h; prev_h.Init((ulong)H); prev_h.Fill(0.0);

      for(int t = 0; t < T; t++) {
         vector z_t; z_t.Init((ulong)HF);
         for(int j = 0; j < H; j++) z_t[j] = prev_h[j];
         for(int j = 0; j < F; j++) z_t[H + j] = in_data[t * F + j];

         for(int j = 0; j < HF; j++) m_z_in[t][j] = z_t[j];

         // Compute raw linear projections for r and z gates
         vector raw = m_W.MatMul(z_t) + m_b;

         if(SanitizeVector(raw, 0.0) && !m_warnedNonFinite) {
            PrintFormat("[ForgeAI] %s: valor no finito en paso %d; sustituido por 0.0.", m_name, t);
            m_warnedNonFinite = true;
         }

         for(int k = 0; k < H; k++) {
            double r_val = Sigmoid(raw[k]);
            double z_val = Sigmoid(raw[H + k]);

            m_r[t][k]   = r_val;
            m_z_g[t][k] = z_val;
         }

         // Estado candidato: h~ = tanh(W_h * [r ⊙ h_{t-1}; x_t] + b_h)
         // La puerta reset se aplica aqui; si no, r no influye en la salida y
         // su gradiente es nulo (BPTT inconsistente con el paso forward).
         vector z_cand; z_cand.Init((ulong)HF);
         for(int j = 0; j < H; j++) z_cand[j] = m_r[t][j] * prev_h[j];
         for(int j = 0; j < F; j++) z_cand[H + j] = in_data[t * F + j];

         for(int k = 0; k < H; k++) {
            // Proyeccion del estado candidato con la puerta reset aplicada
            // (solo filas [2H, 3H) de m_W pertenecen al candidato)
            double cand_pre = m_b[2 * H + k];
            for(int j = 0; j < HF; j++) cand_pre += m_W[2 * H + k][j] * z_cand[j];
            cand_pre = SanitizeValue(cand_pre, 0.0);

            double h_c = MathTanh(cand_pre);
            m_h_cand[t][k] = h_c;

            // GRU output update: h_t = (1 - z) * prev_h + z * h_cand
            double h_val = (1.0 - m_z_g[t][k]) * prev_h[k] + m_z_g[t][k] * h_c;
            m_h[t][k] = h_val;
            prev_h[k] = h_val;
         }
      }

      if(m_returnSeq) {
         out_data.Init((ulong)(T * H));
         for(int t = 0; t < T; t++)
            for(int k = 0; k < H; k++) out_data[t * H + k] = m_h[t][k];
      } else {
         out_data.Init((ulong)H);
         for(int k = 0; k < H; k++) out_data[k] = m_h[T - 1][k];
      }
   }

   virtual void Backward(const vector &in_data, const vector &grad_out, vector &grad_in) {
      if(!m_built) {
         grad_in.Init((ulong)m_inputSize); grad_in.Fill(0.0);
         return;
      }

      int H = m_units;
      int F = m_features;
      int T = m_timesteps;
      int HF = H + F;

      grad_in.Init((ulong)m_inputSize); grad_in.Fill(0.0);

      vector dh_next; dh_next.Init((ulong)H); dh_next.Fill(0.0);

      for(int t = T - 1; t >= 0; t--) {
         vector dh_t; dh_t.Init((ulong)H);
         for(int k = 0; k < H; k++) {
            double g_ext = m_returnSeq ? grad_out[t * H + k] : ((t == T - 1) ? grad_out[k] : 0.0);
            dh_t[k] = g_ext + dh_next[k];
         }

         vector gate_deltas; gate_deltas.Init((ulong)(3 * H));
         vector z_t; z_t.Init((ulong)HF);
         for(int j = 0; j < HF; j++) z_t[j] = m_z_in[t][j];
         // Delta acumulada solo en las filas del candidato [2H, 3H)
         vector dc_cand; dc_cand.Init((ulong)(3 * H)); dc_cand.Fill(0.0);

         for(int k = 0; k < H; k++) {
            double prev_h = (t > 0) ? m_h[t - 1][k] : 0.0;
            // La puerta reset se resuelve tras proyectar dh_c_raw con W_h
            double z_val  = m_z_g[t][k];
            double h_c    = m_h_cand[t][k];

            double dh_cand = dh_t[k] * z_val;
            double dz_val  = dh_t[k] * (h_c - prev_h);

            double dh_c_raw = dh_cand * (1.0 - h_c * h_c);
            double dz_raw   = dz_val * z_val * (1.0 - z_val);
            dc_cand[2 * H + k] = dh_c_raw;

            gate_deltas[k]         = 0.0; // puerta reset: se completa con dz_cand
            gate_deltas[H + k]     = dz_raw;
            gate_deltas[2 * H + k] = dh_c_raw;

            dh_next[k] = dh_t[k] * (1.0 - z_val); // + W^T*deltas (ver abajo)
         }

         // dz_cand = W_h^T * dh_c_raw: contribucion del candidato a la puerta
         // reset y al estado anterior (solo las filas [2H, 3H) de m_W importan)
         vector dz_cand = dc_cand.MatMul(m_W);
         for(int k = 0; k < H; k++) {
            double prev_h = (t > 0) ? m_h[t - 1][k] : 0.0;
            double r_val  = m_r[t][k];
            gate_deltas[k] = dz_cand[k] * prev_h * r_val * (1.0 - r_val);
         }

         m_dW += gate_deltas.Outer(z_t);
         m_db += gate_deltas;

         vector dz_in = gate_deltas.MatMul(m_W);
         // El estado anterior tambien influye a traves de las tres puertas.
         // La entrada del candidato es [r ⊙ h]: dz_in la trata como [h] sin
         // escalar, por lo que aqui se corrige con el factor r.
         for(int k = 0; k < H; k++) {
            double r_val = m_r[t][k];
            dh_next[k] += dz_in[k] - (1.0 - r_val) * dz_cand[k];
         }
         for(int j = 0; j < F; j++) grad_in[t * F + j] = dz_in[H + j];
      }
   }

   virtual void UpdateWeights(CBaseOptimizer *opt) {
      if(m_trainable && opt != NULL) {
         opt.Update(m_W, m_dW, m_mW, m_vW);
         opt.Update(m_b, m_db, m_mb, m_vb);
      }
   }

   virtual void ZeroGrad() {
      m_dW.Fill(0.0);
      m_db.Fill(0.0);
   }

   virtual int OutputSize() const {
      return m_returnSeq ? (m_timesteps * m_units) : m_units;
   }
   int InputSize() const { return m_inputSize; }

   virtual void SaveWeights(int fh) const {
      FAI_WriteMatrix(fh, m_W);
      FAI_WriteVector(fh, m_b);
   }

   virtual bool LoadWeights(int fh) {
      if(!m_built) return false;
      matrix W; vector b;
      ulong rows = (ulong)(3 * m_units);
      ulong cols = (ulong)(m_units + m_features);
      if(!FAI_ReadMatrix(fh, W, rows, cols)) return false;
      if(!FAI_ReadVector(fh, b, rows)) return false;
      m_W = W; m_b = b;
      return true;
   }

   virtual void SaveState(int fh) const {
      FAI_WriteMatrix(fh, m_mW); FAI_WriteMatrix(fh, m_vW);
      FAI_WriteVector(fh, m_mb); FAI_WriteVector(fh, m_vb);
   }

   virtual bool LoadState(int fh) {
      if(!m_built) return false;
      matrix mW, vW; vector mb, vb;
      ulong rows = (ulong)(3 * m_units);
      ulong cols = (ulong)(m_units + m_features);
      if(!FAI_ReadMatrix(fh, mW, rows, cols)) return false;
      if(!FAI_ReadMatrix(fh, vW, rows, cols)) return false;
      if(!FAI_ReadVector(fh, mb, rows)) return false;
      if(!FAI_ReadVector(fh, vb, rows)) return false;
      m_mW = mW; m_vW = vW; m_mb = mb; m_vb = vb;
      return true;
   }
};

#endif
