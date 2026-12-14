//+------------------------------------------------------------------+
//|                                           CForgeCanvasHUD.mqh   |
//|                     ForgeAI Framework - Interactive Canvas HUD  |
//+------------------------------------------------------------------+
#property copyright "ForgeAI Framework"
#property link      "https://github.com/forgeai"
#property version   "1.00"

#include <Canvas/Canvas.mqh>

class CForgeCanvasHUD
  {
private:
   CCanvas     m_canvas;
   string      m_objName;
   int         m_posX;
   int         m_posY;
   int         m_width;
   int         m_height;
   bool        m_isDragging;
   int         m_dragOffX;
   int         m_dragOffY;
   uint        m_bgColor;
   uint        m_headerColor;
   uint        m_textColor;

public:
   CForgeCanvasHUD()
     {
      m_objName     = "ForgeAI_CanvasHUD";
      m_posX        = 20;
      m_posY        = 40;
      m_width       = 330;
      m_height      = 240;
      m_isDragging  = false;
      m_dragOffX    = 0;
      m_dragOffY    = 0;
      m_bgColor     = ColorToARGB(C'20,24,32', 220);  // Dark glass
      m_headerColor = ColorToARGB(C'0,180,255', 255); // Cyan header accent
      m_textColor   = ColorToARGB(C'240,245,250', 255);
     }

   ~CForgeCanvasHUD()
     {
      Destroy();
     }

   void Destroy()
     {
      ChartSetInteger(0, CHART_MOUSE_SCROLL, true);
      m_canvas.Destroy();
      ObjectDelete(0, m_objName);
     }

   bool Init(const string objName = "ForgeAI_CanvasHUD", const int x = 20, const int y = 40)
     {
      m_objName = objName;
      m_posX    = x;
      m_posY    = y;

      if(!m_canvas.CreateBitmapLabel(0, 0, m_objName, m_posX, m_posY, m_width, m_height, COLOR_FORMAT_ARGB_NORMALIZE))
         return(false);

      ObjectSetInteger(0, m_objName, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, m_objName, OBJPROP_SELECTED, false);
      ObjectSetInteger(0, m_objName, OBJPROP_ZORDER, 100);

      m_canvas.FontSet("Calibri", 13, FW_BOLD);
      ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, true);
      return(true);
     }

   void DrawProgressBar(const int x, const int y, const int w, const int h, const double pct, const uint barColor, const string label)
     {
      m_canvas.Rectangle(x, y, x + w, y + h, ColorToARGB(C'80,90,100', 255));
      const int fillW = (int)MathRound((w - 2) * MathMin(1.0, MathMax(0.0, pct)));
      if(fillW > 0) m_canvas.FillRectangle(x + 1, y + 1, x + fillW, y + h - 1, barColor);
      m_canvas.TextOut(x, y - 14, StringFormat("%s: %.1f%%", label, pct * 100.0), m_textColor);
     }

   void Render(const string symbol, const ENUM_TIMEFRAMES tf,
               const double mainVal, const double cloudVal, const double slope, const double angle,
               const int dir, const double probProfitable, const double probUnprofitable,
               const double tickBuyRatio, const double atr, const int spread,
               const int activePos, const double totalVol, const double marginLvl)
     {
      m_canvas.Erase(0);

      // Dark Glass Background
      m_canvas.FillRectangle(0, 0, m_width, m_height, m_bgColor);
      m_canvas.Rectangle(0, 0, m_width - 1, m_height - 1, ColorToARGB(C'60,70,90', 255));

      // Drag Header Bar
      m_canvas.FillRectangle(1, 1, m_width - 2, 26, ColorToARGB(C'30,40,55', 240));
      m_canvas.Line(1, 26, m_width - 2, 26, m_headerColor);
      m_canvas.TextOut(10, 5, StringFormat("ForgeAI Direct Profit HUD | %s %s", symbol, EnumToString(tf)), m_headerColor);

      // Section 1: TrendFlow Indicators
      string strDir = (dir == 0) ? "ALCISTA (VERDE)" : ((dir == 1) ? "BAJISTA (ROJO)" : "LATERAL (GRIS)");
      uint dirColor = (dir == 0) ? ColorToARGB(C'0,230,160', 255) : ((dir == 1) ? ColorToARGB(C'255,70,100', 255) : ColorToARGB(C'160,170,180', 255));

      m_canvas.TextOut(10, 32, "Color de Línea:", m_textColor);
      m_canvas.TextOut(130, 32, strDir, dirColor);

      m_canvas.TextOut(10, 50, StringFormat("TrendFlow: %.2f  |  Nube: %.2f", mainVal, cloudVal), m_textColor);
      m_canvas.TextOut(10, 68, StringFormat("Ángulo: %.2f°  |  Pendiente: %.4f", angle, slope), m_textColor);
      m_canvas.TextOut(10, 86, StringFormat("Spread: %d pts  |  ATR: %.2f", spread, atr), m_textColor);

      // Section 2: ForgeAI Profitability Prediction
      m_canvas.Line(10, 106, m_width - 10, 106, ColorToARGB(C'50,60,75', 255));
      m_canvas.TextOut(10, 111, "ForgeAI Predicción de Rentabilidad:", m_headerColor);

      DrawProgressBar(10, 138, 145, 10, probProfitable, ColorToARGB(C'0,230,160', 255), "RENTABLE (>=0)");
      DrawProgressBar(165, 138, 145, 10, probUnprofitable, ColorToARGB(C'255,70,100', 255), "PERDIDA (<0)");

      // Section 3: Risk, Margins and Positions
      m_canvas.Line(10, 158, m_width - 10, 158, ColorToARGB(C'50,60,75', 255));
      string marginStr = (marginLvl > 0.0) ? StringFormat("%.1f%%", marginLvl) : "Sin Margen En Uso";
      uint marginColor = (marginLvl >= 350.0 || marginLvl == 0.0) ? ColorToARGB(C'0,230,160', 255) : ColorToARGB(C'255,70,100', 255);

      m_canvas.TextOut(10, 164, StringFormat("Equidad: $%.2f", AccountInfoDouble(ACCOUNT_EQUITY)), m_textColor);
      m_canvas.TextOut(10, 181, "Nivel de Margen:", m_textColor);
      m_canvas.TextOut(130, 181, marginStr, marginColor);

      m_canvas.TextOut(10, 199, StringFormat("Posiciones Activas: %d (Vol: %.2f)", activePos, totalVol), m_textColor);
      m_canvas.TextOut(10, 219, "Arrastra la barra azul para mover HUD", ColorToARGB(C'120,130,145', 255));

      m_canvas.Update();
     }

   void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
     {
      if(id == CHARTEVENT_MOUSE_MOVE)
        {
         const int mx = (int)lparam;
         const int my = (int)dparam;
         const int mouseState = (int)sparam;

         const bool leftBtnDown = ((mouseState & 1) == 1);

         if(leftBtnDown && !m_isDragging)
           {
            if(mx >= m_posX && mx <= m_posX + m_width && my >= m_posY && my <= m_posY + 28)
              {
               m_isDragging = true;
               m_dragOffX   = mx - m_posX;
               m_dragOffY   = my - m_posY;
               ChartSetInteger(0, CHART_MOUSE_SCROLL, false); // Congela el desplazamiento por raton
              }
           }
         else if(!leftBtnDown && m_isDragging)
           {
            m_isDragging = false;
            ChartSetInteger(0, CHART_MOUSE_SCROLL, true); // Restaura el desplazamiento por raton
           }

         if(m_isDragging)
           {
            m_posX = mx - m_dragOffX;
            m_posY = my - m_dragOffY;
            ObjectSetInteger(0, m_objName, OBJPROP_XDISTANCE, m_posX);
            ObjectSetInteger(0, m_objName, OBJPROP_YDISTANCE, m_posY);
            ChartRedraw();
           }
        }
     }
  };
