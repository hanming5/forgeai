//+------------------------------------------------------------------+
//|                                              DatabaseManager.mqh |
//|                         ForgeAI Deep Learning Framework for MQL5 |
//|                                                                  |
//|  SQLite persistence: trade memory + key/value agent state.       |
//|  Optional module: only programs that need a database pay for it. |
//+------------------------------------------------------------------+
#ifndef FORGEAI_DATABASEMANAGER_MQH
#define FORGEAI_DATABASEMANAGER_MQH

//+------------------------------------------------------------------+
//| CDatabaseManager: Handles SQLite persistence for the framework   |
//+------------------------------------------------------------------+
class CDatabaseManager {
private:
   int               m_db;
   string            m_filename;

   bool              Execute(string sql);
   bool              HasColumn(string tableName, string columnName);
   string            Esc(string v) { StringReplace(v, "'", "''"); return v; }

public:
                     CDatabaseManager();
                    ~CDatabaseManager();

   bool              Init(string filename);
   void              Close();

   //--- Trade Memory & Intelligence
   bool              LogTrade(ulong ticket, ulong positionId, string symbol, string timeframe, double entry_conf, double price);
   bool              LogTrade(ulong ticket, string symbol, string timeframe, double entry_conf, double price);
   bool              LogTrade(ulong ticket, string symbol, double entry_conf, double price);
   bool              UpdateTradeResult(ulong ticket, ulong positionId, double profit, double exit_conf);
   bool              UpdateTradeResult(ulong ticket, double profit, double exit_conf);

   //--- Generic State Persistence (Key-Value)
   bool              SaveState(string key, double value);
   bool              LoadState(string key, double &value);

   //--- Metrics & Analytics por Símbolo y Temporalidad
   double            GetAvgConfidence(string symbol, string timeframe = "", bool winners_only = false);
   bool              GetSymbolTimeframeStats(string symbol, string timeframe, int &totalTrades, double &winRate, double &totalProfit, double &avgConf);
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
CDatabaseManager::CDatabaseManager() : m_db(INVALID_HANDLE) {}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
CDatabaseManager::~CDatabaseManager() { Close(); }

//+------------------------------------------------------------------+
//| Check if column exists in table                                  |
//+------------------------------------------------------------------+
bool CDatabaseManager::HasColumn(string tableName, string columnName) {
   if(m_db == INVALID_HANDLE) return false;
   string sql = StringFormat("PRAGMA table_info('%s');", Esc(tableName));
   int request = DatabasePrepare(m_db, sql);
   if(request == INVALID_HANDLE) return false;

   bool found = false;
   while(DatabaseRead(request)) {
      string col = "";
      if(DatabaseColumnText(request, 1, col)) {
         if(col == columnName) {
            found = true;
            break;
         }
      }
   }
   DatabaseFinalize(request);
   return found;
}

//+------------------------------------------------------------------+
//| Initialize and Create Tables                                     |
//+------------------------------------------------------------------+
bool CDatabaseManager::Init(string filename) {
   if(filename == "" || filename == NULL) { Print("[ForgeAI] DB Error: nombre de archivo vacío."); return false; }
   m_filename = filename;
   m_db = DatabaseOpen(m_filename, DATABASE_OPEN_READWRITE | DATABASE_OPEN_CREATE | DATABASE_OPEN_COMMON);

   if(m_db == INVALID_HANDLE) {
      Print("[ForgeAI] DB Error: Failed to open database ", m_filename, ". Error: ", GetLastError());
      return false;
   }

   // Tabla: Trade Memory con columnas de PositionID, Símbolo y Temporalidad
   Execute("CREATE TABLE IF NOT EXISTS TradeMemory ("
           "Ticket INTEGER PRIMARY KEY,"
           "PositionID INTEGER DEFAULT 0,"
           "Symbol TEXT,"
           "Timeframe TEXT,"
           "EntryTime DATETIME DEFAULT CURRENT_TIMESTAMP,"
           "EntryConf REAL,"
           "EntryPrice REAL,"
           "Profit REAL DEFAULT 0,"
           "ExitConf REAL DEFAULT 0,"
           "Status INTEGER DEFAULT 0);"); // 0: Open, 1: Closed

   // Asegurar existencia de las columnas en tablas legacy
   if(!HasColumn("TradeMemory", "Timeframe")) {
      Execute("ALTER TABLE TradeMemory ADD COLUMN Timeframe TEXT;");
   }
   if(!HasColumn("TradeMemory", "PositionID")) {
      Execute("ALTER TABLE TradeMemory ADD COLUMN PositionID INTEGER DEFAULT 0;");
   }

   // Tabla: Generic State
   Execute("CREATE TABLE IF NOT EXISTS AgentState ("
           "Key TEXT PRIMARY KEY,"
           "Value REAL,"
           "UpdatedAt DATETIME DEFAULT CURRENT_TIMESTAMP);");

   return true;
}

//+------------------------------------------------------------------+
//| Close Database                                                   |
//+------------------------------------------------------------------+
void CDatabaseManager::Close() {
   if(m_db != INVALID_HANDLE) {
      DatabaseClose(m_db);
      m_db = INVALID_HANDLE;
   }
}

//+------------------------------------------------------------------+
//| Execute SQL Command                                              |
//+------------------------------------------------------------------+
bool CDatabaseManager::Execute(string sql) {
   if(m_db == INVALID_HANDLE) return false;
   if(!DatabaseExecute(m_db, sql)) {
      Print("[ForgeAI] SQL Error: ", GetLastError(), " in query: ", sql);
      return false;
   }
   return true;
}

//+------------------------------------------------------------------+
//| Log Trade Entry con Símbolo, Temporalidad y PositionID          |
//+------------------------------------------------------------------+
bool CDatabaseManager::LogTrade(ulong ticket, ulong positionId, string symbol, string timeframe, double entry_conf, double price) {
   ulong posId = (positionId > 0) ? positionId : ticket;
   string sql = StringFormat("INSERT OR REPLACE INTO TradeMemory (Ticket, PositionID, Symbol, Timeframe, EntryConf, EntryPrice, Status) "
                             "VALUES (%I64u, %I64u, '%s', '%s', %.4f, %.5f, 0);",
                             ticket, posId, Esc(symbol), Esc(timeframe), entry_conf, price);
   return Execute(sql);
}

// Overload para compatibilidad con código existente
bool CDatabaseManager::LogTrade(ulong ticket, string symbol, string timeframe, double entry_conf, double price) {
   return LogTrade(ticket, ticket, symbol, timeframe, entry_conf, price);
}

// Overload para compatibilidad con código existente
bool CDatabaseManager::LogTrade(ulong ticket, string symbol, double entry_conf, double price) {
   return LogTrade(ticket, ticket, symbol, "", entry_conf, price);
}

//+------------------------------------------------------------------+
//| Update Trade Result (Correlación Ticket ↔ Posición)              |
//+------------------------------------------------------------------+
bool CDatabaseManager::UpdateTradeResult(ulong ticket, ulong positionId, double profit, double exit_conf) {
   if(ticket == 0 && positionId == 0) return false;

   string whereClause = "";
   if(ticket > 0 && positionId > 0) {
      whereClause = StringFormat("(Ticket = %I64u OR PositionID = %I64u)", ticket, positionId);
   }
   else if(ticket > 0) {
      whereClause = StringFormat("(Ticket = %I64u OR PositionID = %I64u)", ticket, ticket);
   }
   else {
      whereClause = StringFormat("PositionID = %I64u", positionId);
   }

   string sql = StringFormat("UPDATE TradeMemory SET Profit = %.2f, ExitConf = %.4f, Status = 1 "
                             "WHERE %s AND Status = 0;", profit, exit_conf, whereClause);
   return Execute(sql);
}

// Overload de conveniencia cuando ticket == positionId o se consulta por ticket
bool CDatabaseManager::UpdateTradeResult(ulong ticket, double profit, double exit_conf) {
   return UpdateTradeResult(ticket, ticket, profit, exit_conf);
}

//+------------------------------------------------------------------+
//| Save Key-Value State                                             |
//+------------------------------------------------------------------+
bool CDatabaseManager::SaveState(string key, double value) {
   string sql = StringFormat("INSERT OR REPLACE INTO AgentState (Key, Value, UpdatedAt) "
                             "VALUES ('%s', %.6f, CURRENT_TIMESTAMP);", Esc(key), value);
   return Execute(sql);
}

//+------------------------------------------------------------------+
//| Load Key-Value State                                             |
//+------------------------------------------------------------------+
bool CDatabaseManager::LoadState(string key, double &value) {
   if(m_db == INVALID_HANDLE) return false;
   string sql = StringFormat("SELECT Value FROM AgentState WHERE Key = '%s';", Esc(key));
   int request = DatabasePrepare(m_db, sql);
   if(request == INVALID_HANDLE) return false;

   bool res = false;
   if(DatabaseRead(request)) {
      DatabaseColumnDouble(request, 0, value);
      res = true;
   }

   DatabaseFinalize(request);
   return res;
}

//+------------------------------------------------------------------+
//| Get Analytics: Promedio de Confianza filtrado por Símbolo y TF   |
//+------------------------------------------------------------------+
double CDatabaseManager::GetAvgConfidence(string symbol, string timeframe = "", bool winners_only = false) {
   if(m_db == INVALID_HANDLE) return 0;
   string filter = winners_only ? " AND Profit > 0" : "";
   if(timeframe != "" && timeframe != NULL)
      filter += StringFormat(" AND Timeframe = '%s'", Esc(timeframe));

   string sql = StringFormat("SELECT AVG(EntryConf) FROM TradeMemory WHERE Symbol = '%s'%s;", Esc(symbol), filter);

   int request = DatabasePrepare(m_db, sql);
   if(request == INVALID_HANDLE) return 0;

   double avg = 0;
   if(DatabaseRead(request)) DatabaseColumnDouble(request, 0, avg);

   DatabaseFinalize(request);
   return avg;
}

//+------------------------------------------------------------------+
//| Métricas Estadísticas filtradas por Símbolo y Temporalidad       |
//+------------------------------------------------------------------+
bool CDatabaseManager::GetSymbolTimeframeStats(string symbol, string timeframe, int &totalTrades, double &winRate, double &totalProfit, double &avgConf) {
   totalTrades = 0; winRate = 0.0; totalProfit = 0.0; avgConf = 0.0;
   if(m_db == INVALID_HANDLE) return false;

   string filterTF = (timeframe != "" && timeframe != NULL) ? StringFormat(" AND Timeframe = '%s'", Esc(timeframe)) : "";
   string sql = StringFormat("SELECT COUNT(*), SUM(CASE WHEN Profit > 0 THEN 1 ELSE 0 END), SUM(Profit), AVG(EntryConf) "
                             "FROM TradeMemory WHERE Symbol = '%s'%s AND Status = 1;", Esc(symbol), filterTF);

   int request = DatabasePrepare(m_db, sql);
   if(request == INVALID_HANDLE) return false;

   if(DatabaseRead(request)) {
      long count = 0, wins = 0;
      DatabaseColumnLong(request, 0, count);
      DatabaseColumnLong(request, 1, wins);
      DatabaseColumnDouble(request, 2, totalProfit);
      DatabaseColumnDouble(request, 3, avgConf);

      totalTrades = (int)count;
      if(totalTrades > 0)
         winRate = ((double)wins / (double)totalTrades) * 100.0;
   }

   DatabaseFinalize(request);
   return (totalTrades > 0);
}

#endif // FORGEAI_DATABASEMANAGER_MQH
