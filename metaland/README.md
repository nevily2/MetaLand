# 🏙️ Metaverse Land Registry Contract

A **Clarity smart contract** for managing tokenized virtual land plots in a decentralized metaverse.  
It enables **land ownership, trading, auctions, development, taxation, and resource generation** within a grid-based world.

---

## ✨ Features

- **Virtual World Grid**  
  - Configurable `world-size-x` × `world-size-y` (default: 1000 × 1000).  
  - Each coordinate `(x, y)` represents a unique land plot.

- **Land Ownership & Trading**
  - Purchase unclaimed land plots directly from the system.
  - List plots for sale on the marketplace.
  - Buy land from other owners with built-in marketplace fee handling.
  - Track ownership history and land valuation.

- **Auction System**
  - Start time-limited auctions for land plots.
  - Place competitive bids with a minimum increment rule.
  - Refunds for outbid participants.
  - Automatic settlement of land and payments at auction close.

- **Districts & Pricing**
  - Create **districts/regions** with special attributes:
    - Custom `price-multiplier`
    - District-based `tax-rate`
    - Unique `district-type` and `special-features`
  - Dynamic pricing based on **location** (center plots are more valuable).

- **Land Development**
  - Add structures and projects to plots.
  - Investment-based upgrades (`development-level`).
  - Track development type, investment, and completion status.

- **Resource Generation**
  - Each plot can generate resources (`gold`, `silver`, `crystal`, `energy`).
  - Configurable generation rate, last harvest, and total yield.
  - Boost multipliers for resource-rich areas.

- **Taxation**
  - Land plots accrue taxes over time.
  - Districts apply varying tax rates.
  - Track last tax payment per plot.

- **Historical Tracking**
  - Sale history per land plot (`direct`, `marketplace`, `auction`).
  - Bid history for auctions.
  - Development projects log.

---

## ⚙️ Core Data Structures

- **`land-plots`** → All land plots with ownership, pricing, and development data.  
- **`owner-plots`** → Tracks holdings of each principal.  
- **`sale-history`** → Chronological record of land transfers.  
- **`auctions`** / **`auction-bids`** → Auction state and bid logs.  
- **`developments`** → Active and completed development projects.  
- **`resource-generation`** → Resource economy for each plot.  
- **`districts`** → Regional governance, pricing, and taxation zones.

---

## 🚀 Key Public Functions

### Land Management
- `purchase-land (x y)` → Buy unowned land.  
- `list-land-for-sale (x y price)` → List owned land for sale.  
- `remove-land-from-sale (x y)` → Remove land from the marketplace.  
- `buy-land (x y)` → Purchase listed land.

### Auctions
- `start-auction (x y starting-price duration)` → Begin auction for land.  
- `place-bid (auction-id bid-amount)` → Submit a bid.  
- `end-auction (auction-id)` → Close auction and settle.

### Development
- `develop-land (x y development-type investment)` → Invest in upgrades.

### Districts
- `create-district (id name min-x max-x min-y max-y district-type multiplier tax-rate)` → Define governance zones.

---

## 📊 Pricing & Valuation

- **Base Price**: `base-land-price` (default: 1 STX).  
- **Location Multiplier**: Higher near world center.  
- **District Multiplier**: Regional pricing rules.  
- **Final Price Formula**:  

