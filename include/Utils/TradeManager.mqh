//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| Advanced Trade Management (ATM) for Hedged/Primary Pairs        |
//+------------------------------------------------------------------+
//| EXPECTED BEHAVIOR:                                               |
//| • Profitable positions: ATM triggers at 50% TP distance         |
//|   - Partial close (50% volume)                                  |
//|   - Move SL to breakeven                                         |
//|   - Extend TP by configured multiplier                          |
//| • Losing positions: Run to full SL naturally (NO interference)  |
//| • Independent management: Each magic number managed separately  |
//| • Retry persistence: Operations retry until successful          |
//+------------------------------------------------------------------+

#property strict

#include <Trade/Trade.mqh>
#include <Trade/PositionInfo.mqh>
#include <Trade/SymbolInfo.mqh>

struct PositionState
{
    bool halfClosed;
    bool slMovedToBreakeven;
    bool tpExtended;
    double originalTP;
    double originalSL;
    double originalVolume;
    double entryPrice;
    datetime openTime;
    double lastTrailSL;
    datetime lastTrailTime;
    datetime tpExtensionTime;
    double breakevenSL;
    
    void Reset()
    {
        halfClosed = false;
        slMovedToBreakeven = false;
        tpExtended = false;
        originalTP = 0;
        originalSL = 0;
        originalVolume = 0;
        entryPrice = 0;
        openTime = 0;
        lastTrailSL = 0;
        lastTrailTime = 0;
        tpExtensionTime = 0;
        breakevenSL = 0;
    }
};

class CTradeManager
{
private:
    CTrade m_trade;
    int m_magicNumber;
    int m_maxRetries;
    PositionState m_positionStates[];
    string m_trackedSymbols[];
    
    // Advanced trade management settings
    bool m_enableAdvancedTM;
    double m_halfTPTrigger;
    double m_tpExtensionMultiplier;
    double m_trailDistanceFactor;
    
    // Logging control
    bool m_enableLogging;

public:
    CTradeManager(int magicNumber)
    {
        m_magicNumber = magicNumber;
        m_maxRetries = 3;
        m_trade.SetExpertMagicNumber(m_magicNumber);
        m_trade.SetDeviationInPoints(10);
        ArrayResize(m_positionStates, 0);
        ArrayResize(m_trackedSymbols, 0);
        
        // Default advanced trade management settings
        m_enableAdvancedTM = true;
        m_halfTPTrigger = 0.5;
        m_tpExtensionMultiplier = 5.0;
        m_trailDistanceFactor = 0.25;
        
        // Default logging enabled
        m_enableLogging = true;
    }
    
    ~CTradeManager()
    {
        ArrayFree(m_positionStates);
        ArrayFree(m_trackedSymbols);
    }

    bool OpenLongPosition(string symbol, double lotSize, double stopLoss, double takeProfit, string comment = "RSI Long")
    {
        if(lotSize <= 0) return false;
        
        for(int i = 0; i < m_maxRetries; i++)
        {
            if(m_trade.Buy(lotSize, symbol, 0, stopLoss, takeProfit, comment))
            {
                // Initialize position state tracking
                InitializePositionState(symbol, lotSize, stopLoss, takeProfit);
                return true;
            }
            
            // Wait a bit before retry
            Sleep(100);
        }
        
        return false;
    }
    
    bool OpenShortPosition(string symbol, double lotSize, double stopLoss, double takeProfit, string comment = "RSI Short")
    {
        if(lotSize <= 0) return false;
        
        for(int i = 0; i < m_maxRetries; i++)
        {
            if(m_trade.Sell(lotSize, symbol, 0, stopLoss, takeProfit, comment))
            {
                // Initialize position state tracking
                InitializePositionState(symbol, lotSize, stopLoss, takeProfit);
                return true;
            }
            
            // Wait a bit before retry
            Sleep(100);
        }
        
        return false;
    }
    
    bool CloseAllPositions(string symbol)
    {
        return m_trade.PositionClose(symbol);
    }
    
    bool ClosePositionByType(string symbol, int orderType)
    {
        return m_trade.PositionClose(symbol);
    }
    
    // Get current positions
    ulong GetPositionTicket(string symbol)
    {
        for(int i = 0; i < PositionsTotal(); i++)
        {
            if(PositionGetTicket(i) > 0)
            {
                if(PositionGetString(POSITION_SYMBOL) == symbol && 
                   PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                {
                    return PositionGetTicket(i);
                }
            }
        }
        return 0;
    }
    
    bool HasOpenPosition(string symbol)
    {
        // Search through all positions to find one with our magic number
        for(int i = 0; i < PositionsTotal(); i++)
        {
            if(PositionGetTicket(i) > 0)
            {
                if(PositionGetString(POSITION_SYMBOL) == symbol && 
                   PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                {
                    return true;
                }
            }
        }
        return false;
    }
    
    bool HasOpenLongPosition(string symbol)
    {
        for(int i = 0; i < PositionsTotal(); i++)
        {
            if(PositionGetTicket(i) > 0)
            {
                if(PositionGetString(POSITION_SYMBOL) == symbol && 
                   PositionGetInteger(POSITION_MAGIC) == m_magicNumber &&
                   PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY)
                {
                    return true;
                }
            }
        }
        return false;
    }
    
    bool HasOpenShortPosition(string symbol)
    {
        for(int i = 0; i < PositionsTotal(); i++)
        {
            if(PositionGetTicket(i) > 0)
            {
                if(PositionGetString(POSITION_SYMBOL) == symbol && 
                   PositionGetInteger(POSITION_MAGIC) == m_magicNumber &&
                   PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_SELL)
                {
                    return true;
                }
            }
        }
        return false;
    }
    
    // Get position profit
    double GetPositionProfit(string symbol)
    {
        for(int i = 0; i < PositionsTotal(); i++)
        {
            if(PositionGetTicket(i) > 0)
            {
                if(PositionGetString(POSITION_SYMBOL) == symbol && 
                   PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                {
                    return PositionGetDouble(POSITION_PROFIT);
                }
            }
        }
        return 0;
    }
    
    // Check if any position exists on symbol (regardless of magic number)
    bool HasAnyPosition(string symbol)
    {
        return PositionSelect(symbol);
    }
    
    // Configure advanced trade management
    void SetAdvancedTradeManagement(bool enable, double halfTPTrigger, double tpExtensionMultiplier, double trailDistanceFactor)
    {
        m_enableAdvancedTM = enable;
        m_halfTPTrigger = halfTPTrigger;
        m_tpExtensionMultiplier = tpExtensionMultiplier;
        m_trailDistanceFactor = trailDistanceFactor;
    }
    
    // Configure logging control
    void SetLoggingEnabled(bool enable)
    {
        m_enableLogging = enable;
    }
    
    // Advanced Trade Management Methods
    void ManagePosition(string symbol)
    {
        if(!m_enableAdvancedTM) return;
        
        // Find position with our magic number
        ulong positionTicket = 0;
        for(int i = 0; i < PositionsTotal(); i++)
        {
            if(PositionGetTicket(i) > 0)
            {
                if(PositionGetString(POSITION_SYMBOL) == symbol && 
                   PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                {
                    positionTicket = PositionGetTicket(i);
                    break;
                }
            }
        }
        
        if(positionTicket == 0) return; // No position found with our magic number
        
        // Select the specific position by ticket
        if(!PositionSelectByTicket(positionTicket)) return;
        
        int index = GetSymbolIndex(symbol);
        if(index < 0) return;
        
        double currentPrice = (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY) ? 
                             SymbolInfoDouble(symbol, SYMBOL_BID) : 
                             SymbolInfoDouble(symbol, SYMBOL_ASK);
        
        double entryPrice = m_positionStates[index].entryPrice;
        double originalTP = m_positionStates[index].originalTP;
        double originalSL = m_positionStates[index].originalSL;
        bool isLong = (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY);
        datetime currentTime = TimeCurrent();
        
        // Calculate distances to TP and SL
        double tpDistance = MathAbs(originalTP - entryPrice);
        double slDistance = MathAbs(originalSL - entryPrice);
        double tpTriggerDistance = tpDistance * m_halfTPTrigger;
        double slTriggerDistance = slDistance * m_halfTPTrigger;
        
        // Calculate favorable movement (toward TP) and unfavorable movement (toward SL)
        double favorableMovement = 0.0;
        double unfavorableMovement = 0.0;
        
        if(isLong)
        {
            // For long positions: favorable = upward, unfavorable = downward
            favorableMovement = MathMax(0, currentPrice - entryPrice);
            unfavorableMovement = MathMax(0, entryPrice - currentPrice);
        }
        else
        {
            // For short positions: favorable = downward, unfavorable = upward
            favorableMovement = MathMax(0, entryPrice - currentPrice);
            unfavorableMovement = MathMax(0, currentPrice - entryPrice);
        }
        
        double positionProfit = PositionGetDouble(POSITION_PROFIT);
        
        // Debug logging for advanced trade management
        if(!m_positionStates[index].halfClosed && m_enableLogging)
        {
            Print("DEBUG ATM [", symbol, " Magic:", m_magicNumber, "]: FavMove=", 
                  (int)(favorableMovement / SymbolInfoDouble(symbol, SYMBOL_POINT)), "pts, UnfavMove=",
                  (int)(unfavorableMovement / SymbolInfoDouble(symbol, SYMBOL_POINT)), "pts, TPTrig=",
                  (int)(tpTriggerDistance / SymbolInfoDouble(symbol, SYMBOL_POINT)), "pts, SLTrig=",
                  (int)(slTriggerDistance / SymbolInfoDouble(symbol, SYMBOL_POINT)), "pts, Profit=$", 
                  DoubleToString(positionProfit, 2), ", Entry=", DoubleToString(entryPrice, 5),
                  ", Current=", DoubleToString(currentPrice, 5));
        }
        
        // Trigger ATM ONLY for PROFITABLE positions that reach 50% of TP distance
        // Losing positions should run to full SL naturally without interference
        if(!m_positionStates[index].halfClosed && 
           favorableMovement >= tpTriggerDistance && 
           favorableMovement > 0 && 
           positionProfit > 0)
        {
            // Additional check: Ensure position is actually profitable and moving favorably
            // This prevents ATM from triggering on positions that are temporarily at breakeven
            // but overall in a losing trend
            double profitThreshold = 5.0; // Minimum $5 profit to trigger ATM
            
            if(positionProfit >= profitThreshold)
            {
                if(m_enableLogging)
                    Print("Triggering ATM for PROFITABLE position ", symbol, " [Magic:", m_magicNumber, "] - Favorable movement: ", 
                          (int)(favorableMovement / SymbolInfoDouble(symbol, SYMBOL_POINT)), " points, Trigger: ",
                          (int)(tpTriggerDistance / SymbolInfoDouble(symbol, SYMBOL_POINT)), " points, Profit: $", 
                          DoubleToString(positionProfit, 2));
                ExecuteHalfTPManagement(symbol, index, isLong);
            }
            else
            {
                if(m_enableLogging)
                    Print("ATM trigger conditions met but profit too low for ", symbol, " [Magic:", m_magicNumber, "] - Profit: $", 
                          DoubleToString(positionProfit, 2), " < $", DoubleToString(profitThreshold, 2));
            }
        }
        
        // For losing positions: Let them run to full SL naturally - NO ATM interference
        if(positionProfit < 0)
        {
            // Only log once when position first becomes losing
            static datetime lastLossLog = 0;
            if(currentTime - lastLossLog > 300) // Log every 5 minutes max
            {
                if(m_enableLogging)
                    Print("LOSING position ", symbol, " [Magic:", m_magicNumber, "] running to full SL - Profit: $", 
                          DoubleToString(positionProfit, 2), ", Unfavorable movement: ",
                          (int)(unfavorableMovement / SymbolInfoDouble(symbol, SYMBOL_POINT)), " points");
                lastLossLog = currentTime;
            }
            // No ATM actions for losing positions - they run to full SL
            return;
        }
        
        // Trail stop loss if position has been managed
        if(m_positionStates[index].slMovedToBreakeven)
        {
            TrailStopLoss(symbol, index, currentPrice, isLong);
        }
    }
    
private:
    void InitializePositionState(string symbol, double volume, double stopLoss, double takeProfit)
    {
        // Find position with our magic number
        ulong positionTicket = 0;
        for(int i = 0; i < PositionsTotal(); i++)
        {
            if(PositionGetTicket(i) > 0)
            {
                if(PositionGetString(POSITION_SYMBOL) == symbol && 
                   PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                {
                    positionTicket = PositionGetTicket(i);
                    break;
                }
            }
        }
        
        if(positionTicket == 0) return; // No position found with our magic number
        
        // Select the specific position by ticket
        if(!PositionSelectByTicket(positionTicket)) return;
        
        int index = GetSymbolIndex(symbol);
        if(index < 0)
        {
            // Add new symbol tracking
            int size = ArraySize(m_trackedSymbols);
            ArrayResize(m_trackedSymbols, size + 1);
            ArrayResize(m_positionStates, size + 1);
            m_trackedSymbols[size] = symbol;
            index = size;
        }
        
        m_positionStates[index].Reset();
        m_positionStates[index].originalVolume = volume;
        m_positionStates[index].originalSL = stopLoss;
        m_positionStates[index].originalTP = takeProfit;
        m_positionStates[index].entryPrice = PositionGetDouble(POSITION_PRICE_OPEN);
        m_positionStates[index].openTime = (datetime)PositionGetInteger(POSITION_TIME);
        
        if(m_enableLogging)
            Print("DEBUG: Position state initialized for ", symbol, " [Magic:", m_magicNumber, "] - Entry:", 
                  DoubleToString(m_positionStates[index].entryPrice, 5), ", SL:", DoubleToString(stopLoss, 5), 
                  ", TP:", DoubleToString(takeProfit, 5), ", Volume:", DoubleToString(volume, 3));
    }
    
    int GetSymbolIndex(string symbol)
    {
        for(int i = 0; i < ArraySize(m_trackedSymbols); i++)
        {
            if(m_trackedSymbols[i] == symbol)
                return i;
        }
        return -1;
    }
    
    void ExecuteHalfTPManagement(string symbol, int index, bool isLong)
    {
        if(m_positionStates[index].halfClosed) return;
        
        double currentVolume = PositionGetDouble(POSITION_VOLUME);
        double minLot = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MIN);
        double lotStep = SymbolInfoDouble(symbol, SYMBOL_VOLUME_STEP);
        
        // Calculate half volume with proper normalization
        double halfVolume = currentVolume / 2.0;
        halfVolume = MathFloor(halfVolume / lotStep) * lotStep;
        
        // Ensure half volume is at least minimum lot and less than current volume
        if(halfVolume < minLot)
            halfVolume = minLot;
        
        // Only proceed if we can actually close a meaningful portion
        if(halfVolume >= minLot && halfVolume < currentVolume)
        {
            if(m_enableLogging)
                Print("Attempting to close half position for ", symbol, " - Closing: ", halfVolume, " from total: ", currentVolume);
            
            // Close half position with persistent retries
            if(ClosePartialPositionWithRetries(symbol, halfVolume))
            {
                m_positionStates[index].halfClosed = true;
                
                // Verify the position was actually reduced - find our specific position
                ulong verifyTicket = 0;
                for(int i = 0; i < PositionsTotal(); i++)
                {
                    if(PositionGetTicket(i) > 0)
                    {
                        if(PositionGetString(POSITION_SYMBOL) == symbol && 
                           PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                        {
                            verifyTicket = PositionGetTicket(i);
                            break;
                        }
                    }
                }
                
                if(verifyTicket > 0 && PositionSelectByTicket(verifyTicket))
                {
                    double newVolume = PositionGetDouble(POSITION_VOLUME);
                    if(m_enableLogging)
                        Print("Half position closed for ", symbol, " [Magic:", m_magicNumber, "] - Remaining volume: ", newVolume, " (was ", currentVolume, ")");
                }
                
                // Move SL to breakeven with persistent retries
                if(MoveSLToBreakevenWithRetries(symbol, index, isLong))
                {
                    m_positionStates[index].slMovedToBreakeven = true;
                    if(m_enableLogging)
                        Print("Stop Loss moved to breakeven for ", symbol);
                    
                    // Small delay to ensure SL change is processed
                    Sleep(100);
                    
                    // Refresh position data - find our specific position by magic number
                    ulong refreshTicket = 0;
                    for(int i = 0; i < PositionsTotal(); i++)
                    {
                        if(PositionGetTicket(i) > 0)
                        {
                            if(PositionGetString(POSITION_SYMBOL) == symbol && 
                               PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                            {
                                refreshTicket = PositionGetTicket(i);
                                break;
                            }
                        }
                    }
                    
                    if(refreshTicket == 0 || !PositionSelectByTicket(refreshTicket))
                    {
                        if(m_enableLogging)
                            Print("Error: Cannot refresh position data for ", symbol, " with magic ", m_magicNumber);
                        return;
                    }
                }
                
                // Extend TP by configured multiplier with persistent retries
                if(ExtendTakeProfitWithRetries(symbol, index, isLong))
                {
                    m_positionStates[index].tpExtended = true;
                    if(m_enableLogging)
                        Print("Take Profit extended by ", m_tpExtensionMultiplier, "X for ", symbol);
                    
                    // Small delay to ensure TP extension is processed before trailing starts
                    Sleep(100);
                }
            }
            else
            {
                if(m_enableLogging)
                    Print("Failed to close half position for ", symbol, " - Error: ", GetLastError());
            }
        }
        else
        {
            if(m_enableLogging)
                Print("Cannot close half position for ", symbol, " - Volume too small (", currentVolume, " -> ", halfVolume, ")");
            // Still move SL to breakeven and extend TP even if we can't close half
            if(MoveSLToBreakevenWithRetries(symbol, index, isLong))
            {
                m_positionStates[index].slMovedToBreakeven = true;
                if(m_enableLogging)
                    Print("Stop Loss moved to breakeven for ", symbol, " (no partial close)");
                
                // Small delay and refresh position data
                Sleep(100);
                
                // Find our specific position by magic number
                ulong refreshTicket = 0;
                for(int i = 0; i < PositionsTotal(); i++)
                {
                    if(PositionGetTicket(i) > 0)
                    {
                        if(PositionGetString(POSITION_SYMBOL) == symbol && 
                           PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                        {
                            refreshTicket = PositionGetTicket(i);
                            break;
                        }
                    }
                }
                
                if(refreshTicket == 0 || !PositionSelectByTicket(refreshTicket))
                {
                    if(m_enableLogging)
                        Print("Error: Cannot refresh position data for ", symbol, " with magic ", m_magicNumber);
                    return;
                }
            }
            
            if(ExtendTakeProfitWithRetries(symbol, index, isLong))
            {
                m_positionStates[index].tpExtended = true;
                if(m_enableLogging)
                    Print("Take Profit extended by ", m_tpExtensionMultiplier, "X for ", symbol, " (no partial close)");
            }
            
            m_positionStates[index].halfClosed = true; // Mark as processed
        }
    }
    
    bool ClosePartialPosition(string symbol, double volume)
    {
        // Find position with our magic number
        ulong ticket = 0;
        for(int i = 0; i < PositionsTotal(); i++)
        {
            if(PositionGetTicket(i) > 0)
            {
                if(PositionGetString(POSITION_SYMBOL) == symbol && 
                   PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                {
                    ticket = PositionGetTicket(i);
                    break;
                }
            }
        }
        
        if(ticket == 0) 
        {
            if(m_enableLogging)
                Print("Error: No position found for ", symbol, " with magic ", m_magicNumber);
            return false;
        }
        
        // Select the specific position by ticket
        if(!PositionSelectByTicket(ticket))
        {
            if(m_enableLogging)
                Print("Error: Cannot select position by ticket ", ticket, " for ", symbol);
            return false;
        }
        
        double currentVolume = PositionGetDouble(POSITION_VOLUME);
        if(m_enableLogging)
            Print("Attempting partial close: Ticket=", ticket, ", Symbol=", symbol, ", Magic=", m_magicNumber, ", Volume=", volume, ", Current=", currentVolume);
        
        for(int i = 0; i < m_maxRetries; i++)
        {
            if(m_trade.PositionClosePartial(ticket, volume))
            {
                if(m_enableLogging)
                    Print("Partial close successful for ", symbol);
                return true;
            }
            
            int error = GetLastError();
            if(m_enableLogging)
                Print("Partial close attempt ", (i+1), " failed for ", symbol, " - Error: ", error);
            
            // Wait a bit before retry
            Sleep(100);
        }
        
        if(m_enableLogging)
            Print("All partial close attempts failed for ", symbol);
        return false;
    }
    
    bool ClosePartialPositionWithRetries(string symbol, double volume)
    {
        // Enhanced retry mechanism with exponential backoff
        int maxRetries = 10; // Increased retries for critical operations
        int baseDelay = 100; // Base delay in milliseconds
        
        for(int attempt = 0; attempt < maxRetries; attempt++)
        {
            // Find position with our magic number (refresh each attempt)
            ulong ticket = 0;
            for(int i = 0; i < PositionsTotal(); i++)
            {
                if(PositionGetTicket(i) > 0)
                {
                    if(PositionGetString(POSITION_SYMBOL) == symbol && 
                       PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                    {
                        ticket = PositionGetTicket(i);
                        break;
                    }
                }
            }
            
            if(ticket == 0) 
            {
                if(m_enableLogging)
                    Print("Error: No position found for ", symbol, " with magic ", m_magicNumber, " on attempt ", (attempt + 1));
                Sleep(baseDelay * (attempt + 1)); // Exponential backoff
                continue;
            }
            
            // Select the specific position by ticket
            if(!PositionSelectByTicket(ticket))
            {
                if(m_enableLogging)
                    Print("Error: Cannot select position by ticket ", ticket, " for ", symbol, " on attempt ", (attempt + 1));
                Sleep(baseDelay * (attempt + 1));
                continue;
            }
            
            double currentVolume = PositionGetDouble(POSITION_VOLUME);
            
            // Validate volume is still sufficient
            if(volume >= currentVolume)
            {
                if(m_enableLogging)
                    Print("Warning: Requested volume (", volume, ") >= current volume (", currentVolume, ") for ", symbol, " - adjusting");
                volume = currentVolume * 0.5; // Close exactly half
                double minLot = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MIN);
                double lotStep = SymbolInfoDouble(symbol, SYMBOL_VOLUME_STEP);
                volume = MathFloor(volume / lotStep) * lotStep;
                if(volume < minLot) volume = minLot;
            }
            
            if(m_enableLogging)
                Print("Persistent partial close attempt ", (attempt + 1), "/", maxRetries, ": Ticket=", ticket, 
                      ", Symbol=", symbol, ", Magic=", m_magicNumber, ", Volume=", volume, ", Current=", currentVolume);
            
            if(m_trade.PositionClosePartial(ticket, volume))
            {
                if(m_enableLogging)
                    Print("SUCCESS: Persistent partial close completed for ", symbol, " on attempt ", (attempt + 1));
                
                // Verify the closure was successful
                Sleep(200); // Allow time for position update
                bool verificationPassed = false;
                
                // Re-check position to verify partial closure
                for(int v = 0; v < PositionsTotal(); v++)
                {
                    if(PositionGetTicket(v) > 0)
                    {
                        if(PositionGetString(POSITION_SYMBOL) == symbol && 
                           PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                        {
                            double newVolume = PositionGetDouble(POSITION_VOLUME);
                            if(newVolume < currentVolume)
                            {
                                if(m_enableLogging)
                                    Print("VERIFIED: Position volume reduced from ", currentVolume, " to ", newVolume, " for ", symbol);
                                verificationPassed = true;
                                break;
                            }
                        }
                    }
                }
                
                if(verificationPassed)
                {
                    return true;
                }
                else
                {
                    if(m_enableLogging)
                        Print("WARNING: Partial close reported success but verification failed for ", symbol, " - retrying");
                }
            }
            else
            {
                int error = GetLastError();
                if(m_enableLogging)
                    Print("Persistent partial close attempt ", (attempt + 1), " failed for ", symbol, " - Error: ", error);
                
                // Check if position still exists
                bool positionExists = false;
                for(int check = 0; check < PositionsTotal(); check++)
                {
                    if(PositionGetTicket(check) > 0)
                    {
                        if(PositionGetString(POSITION_SYMBOL) == symbol && 
                           PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                        {
                            positionExists = true;
                            break;
                        }
                    }
                }
                
                if(!positionExists)
                {
                    if(m_enableLogging)
                        Print("Position no longer exists for ", symbol, " - may have been closed externally");
                    return false;
                }
            }
            
            // Exponential backoff delay
            int delay = baseDelay * (int)MathPow(1.5, attempt);
            if(delay > 2000) delay = 2000; // Cap at 2 seconds
            Sleep(delay);
        }
        
        if(m_enableLogging)
            Print("CRITICAL: All ", maxRetries, " persistent partial close attempts failed for ", symbol);
        return false;
    }
    
    bool MoveSLToBreakeven(string symbol, int index, bool isLong)
    {
        // Find and select position with our magic number
        ulong ticket = 0;
        for(int i = 0; i < PositionsTotal(); i++)
        {
            if(PositionGetTicket(i) > 0)
            {
                if(PositionGetString(POSITION_SYMBOL) == symbol && 
                   PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                {
                    ticket = PositionGetTicket(i);
                    break;
                }
            }
        }
        
        if(ticket == 0 || !PositionSelectByTicket(ticket))
        {
            if(m_enableLogging)
                Print("Error: Cannot find/select position for ", symbol, " with magic ", m_magicNumber);
            return false;
        }
        
        double entryPrice = m_positionStates[index].entryPrice;
        double currentTP = PositionGetDouble(POSITION_TP);
        double currentPrice = isLong ? SymbolInfoDouble(symbol, SYMBOL_BID) : SymbolInfoDouble(symbol, SYMBOL_ASK);
        
        // Get broker requirements
        double minStopLevel = SymbolInfoInteger(symbol, SYMBOL_TRADE_STOPS_LEVEL) * SymbolInfoDouble(symbol, SYMBOL_POINT);
        double point = SymbolInfoDouble(symbol, SYMBOL_POINT);
        int digits = (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS);
        
        // Normalize entry price
        entryPrice = NormalizeDouble(entryPrice, digits);
        
        if(m_enableLogging)
        {
            Print("BREAKEVEN ANALYSIS [", symbol, " Magic:", m_magicNumber, "]:");
            Print("  Entry: ", DoubleToString(entryPrice, digits), " | Current: ", DoubleToString(currentPrice, digits));
            Print("  Position: ", isLong ? "LONG" : "SHORT", " | MinStopLevel: ", (int)(minStopLevel/point), " points");
        }
        
        // No immediate closure - always try to set breakeven SL first
        
        // Calculate safe breakeven SL that meets broker requirements
        double breakevenSL = entryPrice;
        double slDistance = MathAbs(currentPrice - breakevenSL);
        
        // If breakeven SL is too close to current price, adjust it
        if(minStopLevel > 0 && slDistance < minStopLevel)
        {
            double adjustment = minStopLevel - slDistance + (2 * point); // Add 2 point buffer
            
            if(isLong)
            {
                // For LONG: move SL down (more conservative)
                breakevenSL = entryPrice - adjustment;
            }
            else
            {
                // For SHORT: move SL up (more conservative)  
                breakevenSL = entryPrice + adjustment;
            }
            
            breakevenSL = NormalizeDouble(breakevenSL, digits);
            if(m_enableLogging)
            {
                Print("  Adjusted breakeven SL to meet broker requirements: ", DoubleToString(breakevenSL, digits));
                Print("  Adjustment: ", (int)(adjustment/point), " points from entry");
            }
        }
        
        // Validate the breakeven SL provides protection
        double protectionDistance = MathAbs(breakevenSL - entryPrice);
        if(protectionDistance > (10 * point)) // More than 10 points from entry
        {
            if(m_enableLogging)
                Print("WARNING: Breakeven SL is ", (int)(protectionDistance/point), " points from entry - not true breakeven");
        }
        
        // Attempt to set the breakeven SL with retries
        if(m_enableLogging)
            Print("Setting breakeven SL for ", symbol, " to ", DoubleToString(breakevenSL, digits));
        
        bool result = false;
        for(int retry = 0; retry < m_maxRetries; retry++)
        {
            result = m_trade.PositionModify(symbol, breakevenSL, currentTP);
            if(result)
            {
                m_positionStates[index].breakevenSL = breakevenSL;
                if(m_enableLogging)
                    Print("Breakeven SL set successfully for ", symbol, " [Magic:", m_magicNumber, "] on attempt ", (retry + 1));
                
                // Verify the SL was actually set
                if(PositionSelectByTicket(ticket))
                {
                    double actualSL = PositionGetDouble(POSITION_SL);
                    if(MathAbs(actualSL - breakevenSL) > point)
                    {
                        Print("WARNING: Actual SL (", DoubleToString(actualSL, digits), 
                              ") differs from requested (", DoubleToString(breakevenSL, digits), ")");
                    }
                }
                break; // Success, exit retry loop
            }
            else
            {
                int error = GetLastError();
                if(m_enableLogging)
                    Print("Breakeven SL attempt ", (retry + 1), " failed for ", symbol, " - Error: ", error);
                if(retry < m_maxRetries - 1)
                {
                    Sleep(100); // Wait before retry
                }
            }
        }
        
        if(!result)
        {
            if(m_enableLogging)
                Print("CRITICAL: All breakeven SL attempts failed for ", symbol, " after ", m_maxRetries, " retries");
        }
        
        return result;
    }
    
    bool MoveSLToBreakevenWithRetries(string symbol, int index, bool isLong)
    {
        // Enhanced retry mechanism for critical breakeven SL setting
        int maxRetries = 15; // More retries for this critical operation
        int baseDelay = 150;
        
        for(int attempt = 0; attempt < maxRetries; attempt++)
        {
            // Find and select position with our magic number (refresh each attempt)
            ulong ticket = 0;
            for(int i = 0; i < PositionsTotal(); i++)
            {
                if(PositionGetTicket(i) > 0)
                {
                    if(PositionGetString(POSITION_SYMBOL) == symbol && 
                       PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                    {
                        ticket = PositionGetTicket(i);
                        break;
                    }
                }
            }
            
            if(ticket == 0)
            {
                if(m_enableLogging)
                    Print("Error: Cannot find position for ", symbol, " with magic ", m_magicNumber, " on breakeven attempt ", (attempt + 1));
                Sleep(baseDelay * (attempt + 1));
                continue;
            }
            
            if(!PositionSelectByTicket(ticket))
            {
                if(m_enableLogging)
                    Print("Error: Cannot select position for ", symbol, " on breakeven attempt ", (attempt + 1));
                Sleep(baseDelay * (attempt + 1));
                continue;
            }
            
            double entryPrice = m_positionStates[index].entryPrice;
            double currentTP = PositionGetDouble(POSITION_TP);
            double currentPrice = isLong ? SymbolInfoDouble(symbol, SYMBOL_BID) : SymbolInfoDouble(symbol, SYMBOL_ASK);
            
            // Get broker requirements
            double minStopLevel = SymbolInfoInteger(symbol, SYMBOL_TRADE_STOPS_LEVEL) * SymbolInfoDouble(symbol, SYMBOL_POINT);
            double point = SymbolInfoDouble(symbol, SYMBOL_POINT);
            int digits = (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS);
            
            // Normalize entry price
            entryPrice = NormalizeDouble(entryPrice, digits);
            
            // Calculate safe breakeven SL that meets broker requirements
            double breakevenSL = entryPrice;
            double slDistance = MathAbs(currentPrice - breakevenSL);
            
            // If breakeven SL is too close to current price, adjust it
            if(minStopLevel > 0 && slDistance < minStopLevel)
            {
                double adjustment = minStopLevel - slDistance + (3 * point); // Add 3 point buffer
                
                if(isLong)
                {
                    // For LONG: move SL down (more conservative)
                    breakevenSL = entryPrice - adjustment;
                }
                else
                {
                    // For SHORT: move SL up (more conservative)  
                    breakevenSL = entryPrice + adjustment;
                }
                
                breakevenSL = NormalizeDouble(breakevenSL, digits);
            }
            
            Print("Persistent breakeven attempt ", (attempt + 1), "/", maxRetries, " for ", symbol, 
                  " [Magic:", m_magicNumber, "] - Setting SL to ", DoubleToString(breakevenSL, digits));
            
            if(m_trade.PositionModify(symbol, breakevenSL, currentTP))
            {
                // Verify the SL was actually set
                Sleep(200); // Allow time for update
                
                if(PositionSelectByTicket(ticket))
                {
                    double actualSL = PositionGetDouble(POSITION_SL);
                    double slDifference = MathAbs(actualSL - breakevenSL);
                    
                    if(slDifference <= (2 * point)) // Allow 2 point tolerance
                    {
                        m_positionStates[index].breakevenSL = actualSL;
                        Print("SUCCESS: Breakeven SL set for ", symbol, " [Magic:", m_magicNumber, "] on attempt ", 
                              (attempt + 1), " - Actual SL: ", DoubleToString(actualSL, digits));
                        return true;
                    }
                    else
                    {
                        Print("WARNING: SL set but differs significantly - Requested: ", DoubleToString(breakevenSL, digits), 
                              ", Actual: ", DoubleToString(actualSL, digits), " - retrying");
                    }
                }
                else
                {
                    if(m_enableLogging)
                        Print("WARNING: Cannot verify SL setting for ", symbol, " - retrying");
                }
            }
            else
            {
                int error = GetLastError();
                if(m_enableLogging)
                    Print("Persistent breakeven attempt ", (attempt + 1), " failed for ", symbol, " - Error: ", error);
                
                // Check if position still exists
                bool positionExists = false;
                for(int check = 0; check < PositionsTotal(); check++)
                {
                    if(PositionGetTicket(check) > 0)
                    {
                        if(PositionGetString(POSITION_SYMBOL) == symbol && 
                           PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                        {
                            positionExists = true;
                            break;
                        }
                    }
                }
                
                if(!positionExists)
                {
                    if(m_enableLogging)
                        Print("Position no longer exists for ", symbol, " during breakeven setting");
                    return false;
                }
            }
            
            // Progressive delay with cap
            int delay = baseDelay * (int)MathPow(1.3, attempt);
            if(delay > 3000) delay = 3000; // Cap at 3 seconds
            Sleep(delay);
        }
        
        Print("CRITICAL: All ", maxRetries, " breakeven SL attempts failed for ", symbol, " [Magic:", m_magicNumber, "]");
        return false;
    }
    
    bool ExtendTakeProfit(string symbol, int index, bool isLong)
    {
        // Find and select position with our magic number
        ulong ticket = 0;
        for(int i = 0; i < PositionsTotal(); i++)
        {
            if(PositionGetTicket(i) > 0)
            {
                if(PositionGetString(POSITION_SYMBOL) == symbol && 
                   PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                {
                    ticket = PositionGetTicket(i);
                    break;
                }
            }
        }
        
        if(ticket == 0 || !PositionSelectByTicket(ticket))
        {
            Print("Error: Cannot find/select position for ", symbol, " with magic ", m_magicNumber);
            return false;
        }
        
        double entryPrice = m_positionStates[index].entryPrice;
        double originalTP = m_positionStates[index].originalTP;
        
        // Use breakeven SL if it was set, otherwise use current SL
        double currentSL = (m_positionStates[index].breakevenSL > 0) ? 
                          m_positionStates[index].breakevenSL : 
                          PositionGetDouble(POSITION_SL);
        
        // Calculate original TP distance
        double originalTPDistance = MathAbs(originalTP - entryPrice);
        
        // Extend TP by configured multiplier
        double newTP;
        if(isLong)
        {
            newTP = entryPrice + (originalTPDistance * m_tpExtensionMultiplier);
        }
        else
        {
            newTP = entryPrice - (originalTPDistance * m_tpExtensionMultiplier);
        }
        
        // Normalize the TP price
        int digits = (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS);
        newTP = NormalizeDouble(newTP, digits);
        
        Print("Extending TP for ", symbol, ": Original=", DoubleToString(originalTP, digits), 
              " -> Extended=", DoubleToString(newTP, digits), " (", m_tpExtensionMultiplier, "X)");
        Print("Using current SL: ", DoubleToString(currentSL, digits), " (should be breakeven)");
        
        // Attempt TP extension with retries
        bool result = false;
        for(int retry = 0; retry < m_maxRetries; retry++)
        {
            result = m_trade.PositionModify(symbol, currentSL, newTP);
            if(result)
            {
                // Update the original TP in our state to the new extended TP
                // This prevents trailing from reverting back to the old TP
                m_positionStates[index].originalTP = newTP;
                m_positionStates[index].tpExtensionTime = TimeCurrent();
                Print("TP extension successful for ", symbol, " - New TP: ", DoubleToString(newTP, digits), " on attempt ", (retry + 1));
                break; // Success, exit retry loop
            }
            else
            {
                int error = GetLastError();
                Print("TP extension attempt ", (retry + 1), " failed for ", symbol, " - Error: ", error);
                if(retry < m_maxRetries - 1)
                {
                    Sleep(100); // Wait before retry
                }
            }
        }
        
        if(!result)
        {
            Print("CRITICAL: All TP extension attempts failed for ", symbol, " after ", m_maxRetries, " retries");
        }
        
        return result;
    }
    
    bool ExtendTakeProfitWithRetries(string symbol, int index, bool isLong)
    {
        // Enhanced retry mechanism for TP extension
        int maxRetries = 12;
        int baseDelay = 150;
        
        for(int attempt = 0; attempt < maxRetries; attempt++)
        {
            // Find and select position with our magic number (refresh each attempt)
            ulong ticket = 0;
            for(int i = 0; i < PositionsTotal(); i++)
            {
                if(PositionGetTicket(i) > 0)
                {
                    if(PositionGetString(POSITION_SYMBOL) == symbol && 
                       PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                    {
                        ticket = PositionGetTicket(i);
                        break;
                    }
                }
            }
            
            if(ticket == 0)
            {
                Print("Error: Cannot find position for ", symbol, " with magic ", m_magicNumber, " on TP extension attempt ", (attempt + 1));
                Sleep(baseDelay * (attempt + 1));
                continue;
            }
            
            if(!PositionSelectByTicket(ticket))
            {
                Print("Error: Cannot select position for ", symbol, " on TP extension attempt ", (attempt + 1));
                Sleep(baseDelay * (attempt + 1));
                continue;
            }
            
            double entryPrice = m_positionStates[index].entryPrice;
            double originalTP = m_positionStates[index].originalTP;
            
            // Use breakeven SL if it was set, otherwise use current SL
            double currentSL = (m_positionStates[index].breakevenSL > 0) ? 
                              m_positionStates[index].breakevenSL : 
                              PositionGetDouble(POSITION_SL);
            
            // Calculate original TP distance
            double originalTPDistance = MathAbs(originalTP - entryPrice);
            
            // Extend TP by configured multiplier
            double newTP;
            if(isLong)
            {
                newTP = entryPrice + (originalTPDistance * m_tpExtensionMultiplier);
            }
            else
            {
                newTP = entryPrice - (originalTPDistance * m_tpExtensionMultiplier);
            }
            
            // Normalize the TP price
            int digits = (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS);
            newTP = NormalizeDouble(newTP, digits);
            
            Print("Persistent TP extension attempt ", (attempt + 1), "/", maxRetries, " for ", symbol, 
                  " [Magic:", m_magicNumber, "] - New TP: ", DoubleToString(newTP, digits), 
                  " (", m_tpExtensionMultiplier, "X from ", DoubleToString(originalTP, digits), ")");
            
            if(m_trade.PositionModify(symbol, currentSL, newTP))
            {
                // Verify the TP was actually set
                Sleep(200); // Allow time for update
                
                if(PositionSelectByTicket(ticket))
                {
                    double actualTP = PositionGetDouble(POSITION_TP);
                    double tpDifference = MathAbs(actualTP - newTP);
                    double point = SymbolInfoDouble(symbol, SYMBOL_POINT);
                    
                    if(tpDifference <= (3 * point)) // Allow 3 point tolerance
                    {
                        // Update the original TP in our state to the new extended TP
                        m_positionStates[index].originalTP = actualTP;
                        m_positionStates[index].tpExtensionTime = TimeCurrent();
                        Print("SUCCESS: TP extended for ", symbol, " [Magic:", m_magicNumber, "] on attempt ", 
                              (attempt + 1), " - Actual TP: ", DoubleToString(actualTP, digits));
                        return true;
                    }
                    else
                    {
                        Print("WARNING: TP set but differs significantly - Requested: ", DoubleToString(newTP, digits), 
                              ", Actual: ", DoubleToString(actualTP, digits), " - retrying");
                    }
                }
                else
                {
                    Print("WARNING: Cannot verify TP extension for ", symbol, " - retrying");
                }
            }
            else
            {
                int error = GetLastError();
                Print("Persistent TP extension attempt ", (attempt + 1), " failed for ", symbol, " - Error: ", error);
                
                // Check if position still exists
                bool positionExists = false;
                for(int check = 0; check < PositionsTotal(); check++)
                {
                    if(PositionGetTicket(check) > 0)
                    {
                        if(PositionGetString(POSITION_SYMBOL) == symbol && 
                           PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                        {
                            positionExists = true;
                            break;
                        }
                    }
                }
                
                if(!positionExists)
                {
                    Print("Position no longer exists for ", symbol, " during TP extension");
                    return false;
                }
            }
            
            // Progressive delay with cap
            int delay = baseDelay * (int)MathPow(1.4, attempt);
            if(delay > 2500) delay = 2500; // Cap at 2.5 seconds
            Sleep(delay);
        }
        
        Print("CRITICAL: All ", maxRetries, " TP extension attempts failed for ", symbol, " [Magic:", m_magicNumber, "]");
        return false;
    }
    
    bool ValidateBreakevenProtection(string symbol, int index, bool isLong)
    {
        // Find and select position with our magic number
        ulong ticket = 0;
        for(int i = 0; i < PositionsTotal(); i++)
        {
            if(PositionGetTicket(i) > 0)
            {
                if(PositionGetString(POSITION_SYMBOL) == symbol && 
                   PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                {
                    ticket = PositionGetTicket(i);
                    break;
                }
            }
        }
        
        if(ticket == 0 || !PositionSelectByTicket(ticket))
        {
            return false; // Position not found
        }
        
        double entryPrice = m_positionStates[index].entryPrice;
        double currentPrice = isLong ? SymbolInfoDouble(symbol, SYMBOL_BID) : SymbolInfoDouble(symbol, SYMBOL_ASK);
        double currentSL = PositionGetDouble(POSITION_SL);
        double positionProfit = PositionGetDouble(POSITION_PROFIT);
        double point = SymbolInfoDouble(symbol, SYMBOL_POINT);
        
        // Check if position is losing money when it should be at breakeven
        bool isLosingMoney = positionProfit < -1.0; // Allow small negative due to spread/commission
        
        // Check if position has moved significantly against us from entry
        bool hasMovedAgainstUs = false;
        double movementFromEntry = 0;
        
        if(isLong)
        {
            movementFromEntry = entryPrice - currentPrice; // Positive if price dropped
            hasMovedAgainstUs = movementFromEntry > (5 * point); // More than 5 points below entry
        }
        else
        {
            movementFromEntry = currentPrice - entryPrice; // Positive if price rose
            hasMovedAgainstUs = movementFromEntry > (5 * point); // More than 5 points above entry
        }
        
        // If position is losing money and has moved against us, breakeven protection failed
        if(isLosingMoney && hasMovedAgainstUs)
        {
            Print("BREAKEVEN PROTECTION FAILURE DETECTED [", symbol, " Magic:", m_magicNumber, "]:");
            Print("  Position Profit: $", DoubleToString(positionProfit, 2));
            Print("  Movement from Entry: ", (int)(movementFromEntry/point), " points against us");
            Print("  Current SL: ", DoubleToString(currentSL, (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS)));
            Print("  Entry Price: ", DoubleToString(entryPrice, (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS)));
            
            // Emergency closure to prevent further losses
            Print("EMERGENCY CLOSURE: Closing position to prevent further losses");
            if(m_trade.PositionClose(symbol))
            {
                Print("Emergency closure successful for ", symbol);
                return false; // Return false to indicate protection failed but was handled
            }
            else
            {
                Print("CRITICAL: Emergency closure failed for ", symbol, " - Error: ", GetLastError());
                return false;
            }
        }
        
        return true; // Breakeven protection is working
    }
    
    void TrailStopLoss(string symbol, int index, double currentPrice, bool isLong)
    {
        // Find and select position with our magic number
        ulong ticket = 0;
        for(int i = 0; i < PositionsTotal(); i++)
        {
            if(PositionGetTicket(i) > 0)
            {
                if(PositionGetString(POSITION_SYMBOL) == symbol && 
                   PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                {
                    ticket = PositionGetTicket(i);
                    break;
                }
            }
        }
        
        if(ticket == 0 || !PositionSelectByTicket(ticket))
        {
            return; // Position not found or cannot select
        }
        
        double currentSL = PositionGetDouble(POSITION_SL);
        double currentTP = PositionGetDouble(POSITION_TP);
        double entryPrice = m_positionStates[index].entryPrice;
        datetime currentTime = TimeCurrent();
        
        // Don't trail immediately after TP extension - give it time to settle
        if(m_positionStates[index].tpExtensionTime > 0 && 
           currentTime - m_positionStates[index].tpExtensionTime < 60)
        {
            return;
        }
        
        // Throttle trailing updates - minimum 30 seconds between updates
        if(currentTime - m_positionStates[index].lastTrailTime < 30)
            return;
        
        // Calculate trailing distance using configured factor
        double originalTPDistance = MathAbs(m_positionStates[index].originalTP - entryPrice);
        double trailDistance = originalTPDistance * m_trailDistanceFactor;
        
        // Minimum movement threshold (5 pips for most pairs)
        double minMovement = 5 * SymbolInfoDouble(symbol, SYMBOL_POINT);
        
        double newSL = currentSL;
        bool shouldUpdate = false;
        
        if(isLong)
        {
            // For long positions, trail SL upward
            double proposedSL = currentPrice - trailDistance;
            if(proposedSL > currentSL && proposedSL > entryPrice)
            {
                // Only update if movement is significant
                if(proposedSL - currentSL >= minMovement)
                {
                    newSL = proposedSL;
                    shouldUpdate = true;
                }
            }
        }
        else
        {
            // For short positions, trail SL downward
            double proposedSL = currentPrice + trailDistance;
            if(proposedSL < currentSL && proposedSL < entryPrice)
            {
                // Only update if movement is significant
                if(currentSL - proposedSL >= minMovement)
                {
                    newSL = proposedSL;
                    shouldUpdate = true;
                }
            }
        }
        
        if(shouldUpdate)
        {
            // Normalize the SL price
            int digits = (int)SymbolInfoInteger(symbol, SYMBOL_DIGITS);
            newSL = NormalizeDouble(newSL, digits);
            
            if(m_trade.PositionModify(symbol, newSL, currentTP))
            {
                m_positionStates[index].lastTrailSL = newSL;
                m_positionStates[index].lastTrailTime = currentTime;
                Print("Trailing SL updated for ", symbol, " - New SL: ", DoubleToString(newSL, digits));
            }
        }
    }
    
public:
    // Clean up position state when position is closed
    void CleanupPositionState(string symbol)
    {
        int index = GetSymbolIndex(symbol);
        if(index >= 0)
        {
            m_positionStates[index].Reset();
        }
    }
    
    // Get position management status for debugging
    string GetPositionStatus(string symbol)
    {
        int index = GetSymbolIndex(symbol);
        if(index < 0) return "No tracking data";
        
        string status = StringFormat("Magic:%d | HalfClosed:%s | BreakevenSL:%s | TPExtended:%s",
                                   m_magicNumber,
                                   m_positionStates[index].halfClosed ? "YES" : "NO",
                                   m_positionStates[index].slMovedToBreakeven ? "YES" : "NO",
                                   m_positionStates[index].tpExtended ? "YES" : "NO");
        
        if(HasOpenPosition(symbol))
        {
            // Find and select position
            for(int i = 0; i < PositionsTotal(); i++)
            {
                if(PositionGetTicket(i) > 0)
                {
                    if(PositionGetString(POSITION_SYMBOL) == symbol && 
                       PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                    {
                        double profit = PositionGetDouble(POSITION_PROFIT);
                        string profitStatus = (profit > 0) ? "PROFITABLE" : "LOSING";
                        status += StringFormat(" | Profit:$%.2f (%s)", profit, profitStatus);
                        break;
                    }
                }
            }
        }
        
        return status;
    }
};
