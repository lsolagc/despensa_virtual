# Despensa Virtual

A household's record of what food and supplies it has at home, how much, and until when, so it knows what to use first and what to buy.

## Language

### Products

**Product**:
A kind of thing the household buys, such as "Arroz Tio João 1 kg", usually identified by a **Barcode**.
_Avoid_: Item, SKU, article

**Barcode**:
The GTIN/EAN number printed on a package that identifies its **Product**.
_Avoid_: EAN code, product code

**Product Lookup**:
Finding a **Product**'s name, brand and picture from its **Barcode** in an open product database, before falling back to **Manual Registration**.
_Avoid_: Search, identification

**Manual Registration**:
Creating a **Product** by typing its details, when **Product Lookup** finds nothing or the **Product** has no **Barcode**.
_Avoid_: Manual entry, custom product

**Unit**:
How a **Product**'s **Quantity** is counted: packages, grams, millilitres and so on.
_Avoid_: Measure, UOM

### Stock

**Pantry**:
Everything the household currently has at home: all **Batches** of all **Products**.
_Avoid_: Inventory, storage, stock list

**Batch**:
An amount of one **Product** that shares one **Expiry Date**, added in one **Restock**.
_Avoid_: Lot, package, entry

**Quantity**:
How much of a **Product** a **Batch** holds, in the **Product**'s **Unit**.
_Avoid_: Amount, count

**Stock**:
The total **Quantity** of one **Product** across all its **Batches** in the **Pantry**.
_Avoid_: Inventory level, balance

**Expiry Date**:
The date printed on a package after which its **Batch** should not be used.
_Avoid_: Best-before, due date, validity

**Restock**:
Adding a new **Batch** to the **Pantry**, usually after shopping.
_Avoid_: Check-in, purchase, entry

**Consumption**:
Removing **Quantity** of a **Product** from the **Pantry** because it was used, always from the **Batch** with the earliest **Expiry Date** first.
_Avoid_: Withdrawal, write-off, usage

**Discard**:
Removing a whole **Batch** from the **Pantry** because it can no longer be used, usually because it expired. Unlike undoing a **Restock**, the **Batch** stays in the history.
_Avoid_: Write-off, throw away, delete

### Alerts

**Minimum Stock**:
The **Stock** level, chosen by the user per **Product**, below which the **Product** is **Running Low**.
_Avoid_: Threshold, reorder point, par level

**Running Low**:
The state of a **Product** whose **Stock** is below its **Minimum Stock**.
_Avoid_: Low stock, ending, out of stock

**Expiring Soon**:
The state of a **Batch** whose **Expiry Date** falls within the **Expiry Warning Window**.
_Avoid_: Near expiry, about to expire

**Expiry Warning Window**:
How many days before an **Expiry Date** a **Batch** becomes **Expiring Soon** (14 by default).
_Avoid_: Alert period, lead time

### Shopping

**Shopping List**:
The **Products** the household plans to buy next.
_Avoid_: Grocery list, cart

**Suggested Item**:
An entry on the **Shopping List** added because its **Product** is **Running Low**.
_Avoid_: Auto item, recommendation

**Manual Item**:
An entry on the **Shopping List** the user added by hand.
_Avoid_: Custom item, extra

**Market Reminder**:
A weekly notification on the phone telling the user what is on the **Shopping List**, so they plan a trip to the market.
_Avoid_: Alert, push, nudge

### Receipts

**Receipt**:
What a supermarket gives for a purchase (NFC-e), as published by the state's tax office. Reading one doesn't change the **Pantry**; its items go there in one **Restock** each, once, after the user checks them.
_Avoid_: Invoice, bill, ticket

**Receipt Item**:
One product on a **Receipt**, named the store's way, with how much was bought, the price of each and the total. It is not a **Product**.
_Avoid_: Line, purchase

**Price History**:
What was paid for one unit of a **Product** each time it was on a **Receipt**, discounts included.
_Avoid_: Cost, price list

**Access Key**:
The 44 digits that identify a **Receipt** in the whole country.
_Avoid_: Receipt number, code
