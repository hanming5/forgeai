//+------------------------------------------------------------------+
//|  Initializers.mqh — weight initialisation strategies             |
//|  Usa MathRand() (respeta MathSrand) para ser reproducible.       |
//+------------------------------------------------------------------+
#ifndef FORGEAI_INITIALIZERS_MQH
#define FORGEAI_INITIALIZERS_MQH

enum ENUM_INITIALIZER {
   INIT_GLOROT_UNIFORM, INIT_GLOROT_NORMAL, INIT_HE_UNIFORM,
   INIT_HE_NORMAL, INIT_ZEROS, INIT_ONES
};

// Uniforme en (0,1), nunca 0 ni 1
double FAI_Uniform() { return ((double)MathRand() + 0.5) / 32768.0; }

// fan_in/fan_out <= 0 producen divisiones por cero: se normalizan a 1
void InitWeights(matrix &W, int fan_in, int fan_out, ENUM_INITIALIZER method=INIT_GLOROT_UNIFORM) {
   if(fan_in  < 1) fan_in  = 1;
   if(fan_out < 1) fan_out = 1;

   double scale = 1.0;
   W.Init((ulong)fan_out, (ulong)fan_in);
   switch(method) {
      case INIT_GLOROT_UNIFORM: scale = MathSqrt(6.0 / (fan_in + fan_out)); break;
      case INIT_GLOROT_NORMAL:  scale = MathSqrt(2.0 / (fan_in + fan_out)); break;
      case INIT_HE_UNIFORM:     scale = MathSqrt(6.0 / fan_in); break;
      case INIT_HE_NORMAL:      scale = MathSqrt(2.0 / fan_in); break;
      case INIT_ZEROS:          W.Fill(0.0); return;
      case INIT_ONES:           W.Fill(1.0); return;
   }

   bool uniform = (method == INIT_GLOROT_UNIFORM || method == INIT_HE_UNIFORM);
   for(ulong r = 0; r < W.Rows(); r++) {
      for(ulong c = 0; c < W.Cols(); c++) {
         if(uniform)
            W[r][c] = scale * (2.0 * FAI_Uniform() - 1.0);
         else
            W[r][c] = scale * MathSqrt(-2.0 * MathLog(FAI_Uniform())) * MathCos(2.0 * M_PI * FAI_Uniform());
      }
   }
}

#endif
