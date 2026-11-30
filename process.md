# 🪡 OM MAVTAR GROUP — સિસ્ટમ ફીચર્સ, પ્રોસેસ ફ્લો અને આવક-ખર્ચ (Income vs Expense) સંપૂર્ણ ગાઇડ

> **સિસ્ટમ વર્ઝન:** v1.0.0 Desktop Production Ready  
> **આર્કિટેક્ચર:** 100% Offline Local SQLite Database (Zero Internet Dependency, Instant Speed)  
> **ટેસ્ટિંગ ગુણવત્તા:** 151 / 151 Automated Unit & Integration Tests Passed (100% Green) | 0 Flutter Analyze Issues  
> **છેલ્લું અપડેટ:** 04 નવેમ્બર 2026  

---

## 📑 અનુક્રમણિકા (Table of Contents)
1. [ભાગ ૧: મુખ્ય સિસ્ટમ પ્રોસેસ ફ્લો (System Process Flows)](#ભાગ-૧-મુખ્ય-સિસ્ટમ-પ્રોસેસ-ફ્લો)
   - ૧.૧ ગ્રાહક જોબવર્ક બિલિંગ & રકમ જમા ફ્લો (Customer Billing & Payment Flow)
   - ૧.૨ કારખાના ખર્ચ મેનેજમેન્ટ, ચેકબોક્સ ફિલ્ટર્સ & PDF રિપોર્ટ્સ (Expense Management & PDF)
   - ૧.૩ કાચો માલ ખરીદી & સપ્લાયર ચલણ સ્લિપ PDF (Material Purchases & Challan PDF)
   - ૧.૪ પ્રોડક્શન સ્ટીચ એન્ટ્રી & બેચ મેટ્રિક્સ (Daily Stitch Production)
   - ૧.૫ કારીગર પગાર, ઉપાડ (Upad) & સેટલમેન્ટ (Employee Payroll & Advances)
2. [ભાગ ૨: આવક અને ખર્ચ (Income vs Expense) સંપૂર્ણ નાણાકીય એન્જિન](#ભાગ-૨-આવક-અને-ખર્ચ-સંપૂર્ણ-નાણાકીય-એન્જિન)
3. [ભાગ ૩: RangeError અને ક્રેશ સુરક્ષા આર્કિટેક્ચર (SafeRangeUtils)](#ભાગ-૩-rangeerror-અને-ક્રેશ-સુરક્ષા-આર્કિટેક્ચર)
4. [ભાગ ૪: ભવિષ્યમાં Live Cloud Database માં રૂપાંતર કરવાનો રોડમેપ](#ભાગ-૪-લાઇવ-ક્લાઉડ-ડેટાબેઝ-રોડમેપ)

---

# ભાગ ૧: મુખ્ય સિસ્ટમ પ્રોસેસ ફ્લો

---

### ૧.૧ ગ્રાહક જોબવર્ક બિલિંગ & રકમ જમા ફ્લો (Customer Billing & Payment Flow)

```
[પાર્ટીનું જોબવર્ક કામ પૂર્ણ]
          │
          ▼
[પગલું ૧: "New Bill / Invoice" બનાવો]
  • પાર્ટી પસંદ કરો (Customer Dropdown)
  • બિલ નંબર (દા.ત. INV-261104-1704)
  • કુલ બિલ રકમ (Total Bill Amount ₹)
  • ડિફોલ્ટ સ્થિતિ: ⏳ "Unpaid (બાકી)" પસંદ થયેલું જ રહેશે
  • (જો પાર્ટીએ માલ ઉપાડતી વખતે જ થોડા એડવાન્સ આપ્યા હોય તો જ 🟡 "Advance" પસંદ કરો)
  • પરિણામ: બિલ ટેબલમાં "UNPAID" તરીકે જમા થશે અને લેવાની બાકી રકમ (Due) ૧૦૦% દેખાશે.
          │
          ▼
[પગલું ૨: પાર્ટી તરફથી રોકડ / UPI પેમેન્ટ આવે ત્યારે]
  • રીત A (ટેબલમાંથી): બિલની સામે આપેલ લીલું "Collect Payment (💳)" બટન દબાવો.
  • રીત B (ટોપ બારમાંથી): હેડર બારમાં આપેલ "+ Receive Payment (જમા નોંધો)" બટન દબાવો.
  • રીત C (પાર્ટી કાર્ડમાંથી): Tab 1 માં ગ્રાહકના કાર્ડ પર "Receive (જમા લો)" બટન દબાવો.
  • પ્રીસેટ શોર્ટકટ્સ:
    - 🟢 "Full Due" (પૂરેપૂરી બાકી રકમ એકસાથે જમા)
    - 🔵 "50% Half" (અડધી રકમ જમા)
    - ✍️ પોતાની મરજી મુજબની કસ્ટમ રકમ
  • સેવ કરતાં જ રસીદ Tab 3 (Payment Receipts Log) માં નોંધાઈ જશે અને બાકી રકમ આપોઆપ ઘટી જશે.
          │
          ▼
[પગલું ૩: જો ભૂલથી બિલ "Paid" થઈ ગયું હોય તો સુધારો (Edit Bill)]
  • ટેબલમાં દરેક બિલની સામે વાદળી પેન્સિલનું "Edit Bill (✏️)" બટન આપેલું છે.
  • ક્લિક કરીને માત્ર ⏳ "Unpaid (બાકી)" બટન દબાવીને Save કરો.
  • બિલ તરત ફરીથી બાકી (Due) થઈ જશે અને "Collect Payment" બટન પાછું આવી જશે.
          │
          ▼
[પગલું ૪: ખોટી રસીદ રદ કરવી (Delete Receipt & Auto-Reversal)]
  • Tab 3 માંથી જો કોઈ રસીદ ડિલીટ કરવામાં આવે, તો સિસ્ટમ ડેટાબેઝ ટ્રાન્ઝેક્શનમાં સુરક્ષિત રીતે તે રકમ પાછી બિલના બાકી લેણાંમાં ઉમેરી દે છે.
```

---

### ૧.૨ કારખાના ખર્ચ મેનેજમેન્ટ, ચેકબોક્સ ફિલ્ટર્સ & PDF રિપોર્ટ્સ

કારખાનાના અસલ વ્યવહાર મુજબ ૧૮ વાસ્તવિક ખર્ચ કેટેગરીઝ દાખલ કરવામાં આવી છે:

1. 🪙 **અંદરનો પરચૂરણ ખર્ચ** (Petty Cash / Loose Expenses)
2. 🚚 **ટેમ્પો ભાડું & ટ્રાન્સપોર્ટ** (Tempo Freight & Goods Delivery)
3. 🤝 **ગ્રાહક સેવા & સાચવણી** (Client Hospitality & Relations)
4. 🖨️ **ઓફિસ ખર્ચ & સ્ટેશનરી** (Office Bills, Files & Stationery)
5. 🪟 **પડદા / કવર / મોઝા** (Curtains, Machine Covers & Dust Sox)
6. 🧵 **બોબીન & સાધનો / જાડા બોબીન** (Bobbin Cases & Stitch Accessories)
7. 💧 **પીવાનું પાણી & પાણી વેરો** (Drinking Jar Water & Local Water Tax)
8. ⛽ **પેટ્રોલ & ઉઘરાણી ખર્ચ** (Petrol, Conveyance & Collection Outward)
9. ⚙️ **મશીન રીપેરિંગ & પાર્ટ્સ** (Machine Maintenance, Mechanics & Spares)
10. ✂️ **દોરા કટિંગનો કટ્ટો** (Thread Cutting Labor Charges)
11. 🏢 **કારખાના ગોડાઉન ભાડું** (Factory Shed / Godown Monthly Rent)
12. ⚡ **લાઈટબિલ / પાવર યુનિટ્સ** (Torrent Power / Electricity Bill)
13. ☕ **ચા-પાણી તેમજ બપોરી નાસ્તો** (Factory Tea, Snacks & Canteen)
14. 👔 **ઇસ્ત્રી & ફોલ્ડિંગ ખર્ચ** (Ironing, Saree Folding & Packing)
15. 💻 **વાઇફાઇ & કમ્પ્યુટર મેન્ટેનન્સ** (Computer Repairing, Wi-Fi & IT)
16. 🔌 **વીજળી વાયરિંગ મેન્ટેનન્સ** (Electrician, Wiring, Tubes & Switches)
17. 🏭 **નવી મશીનરી & સાધન** (Capital Machinery, Motors & Heads)
18. 🛢️ **મશીન ઓઇલિંગ - તેલ** (Machine Oil, Lubricant & Servo Oil)
19. 📦 **અન્ય કારખાના ખર્ચ** (Other Miscellaneous Factory Expenses)

#### ચેકબોક્સ ફિલ્ટર્સ અને PDF એક્સપોર્ટ પ્રક્રિયા:
- **ચેકબોક્સ ફિલ્ટર:** સ્ક્રીન પર દરેક કેટેગરીનું સ્વતંત્ર ચેકબોક્સ આપેલું છે. જે જે કેટેગરી પર ટીક (✓) રાખશો માત્ર એ જ કેટેગરીના ખર્ચાઓ લિસ્ટમાં દેખાશે.
- **Select All / Deselect All:** એક જ ક્લિકમાં બધા ચેકબોક્સ સિલેક્ટ અથવા ખાલી કરી શકાય છે.
- **PDF Export (૨ રિપોર્ટ ફોર્મેટ):**
  1. **Group By Category Report:** દરેક કેટેગરી મુજબ કુલ ખર્ચ અને તેની નીચે વિગતવાર આઇટમ્સનું લિસ્ટ.
  2. **Detailed Itemized Register:** તારીખવાર સંપૂર્ણ ક્રોનોલોજીકલ રજિસ્ટર (કોને ચૂકવ્યા, પેમેન્ટ મોડ, વાઉચર નોંધ).

---

### ૧.૩ કાચો માલ ખરીદી & સપ્લાયર ચલણ સ્લિપ PDF (Material Purchases & Challan PDF)

- **સપ્લાયર ચલણ એન્ટ્રી:** સપ્લાયરનું નામ, ચલણ નંબર, તારીખ, પ્રોડક્ટ્સ (Sequence, Beads, Thread).
- **અડધા / હપ્તા પેમેન્ટ:** ખરીદી ચલણમાં "Record Payment to Supplier" દ્વારા વેપારીને રોકડ કે UPI થી ૧-ક્લિકમાં 50% Half કે Full Payment ચૂકવી શકાય છે.
- **સુરત ટેક્સટાઇલ ઓરિજિનલ પેપર ચલણ ફોર્મેટ:**
  - ભગવતી જરી, ખુશી ફેશન જેવી જ અસલ સુરતી ચલણ સ્લિપ (A4/A5 PDF).
  - દરેક પ્રોડક્ટ માટે સ્વતંત્ર ૧-ક્લિક **PDF Bill** બટન, જેથી ૧ જ સિંગલ આઇટમનું પણ સેપરેટ બિલ જનરેટ કરી શકાય છે.
- **macOS Preview Integration:** પ્રિન્ટ બટન દબાવતા જ macOS Preview એપમાં ૧ સેકન્ડમાં બિલ ખુલે છે, જ્યાંથી ⌘P આપીને કોઈપણ સિસ્ટમ પ્રિન્ટર પર ડાયરેક્ટ પ્રિન્ટ કાઢી શકાય છે.

---

### ૧.૪ પ્રોડક્શન સ્ટીચ એન્ટ્રી & બેચ મેટ્રિક્સ (Daily Stitch Production)

1. **ગણતરી સૂત્ર:**  
   $$\text{રકમ (₹)} = \frac{\text{સ્ટીચ}}{૧૦૦૦} \times \text{ભાવ (Rate)} \times \text{હેડ્સ (Heads)}$$
2. **શિફ્ટ:** Day અથવા Night.
3. **બેચ મેટ્રિક્સ:** M-01 થી M-08 તમામ મશીનોનો હિસાબ એક જ વિન્ડોમાં, આગળના મશીન પર જવાના બદલે એ જ મોડલ ઓપન રહે છે અને મશીન મેન્યુઅલી પસંદ કરી શકાય છે.
4. **સોર્ટિંગ & પેજીનેશન:** તારીખ, સ્ટીચ, રકમ પર Asc/Desc ક્લિક સોર્ટિંગ અને "Show All" પેજીનેશન.

---

### ૧.૫ કારીગર પગાર, ઉપાડ (Upad) & સેટલમેન્ટ (Employee Payroll & Advances)

1. **રોલ મેનેજમેન્ટ:** યુઝર રોલ કેપિટલ કે સ્મોલ ગમે તે રીતે લખે (`operator`, `Operator`), સિસ્ટમ ડુપ્લીકેટ બનવા દેતી નથી અને ટેબલમાં સુંદર **UPPERCASE** માં જ પ્રદર્શિત કરે છે.
2. **ઉપાડ વ્યવસ્થા (Upad Ledger):**
   $$\text{ચૂકવવાપાત્ર ચોખ્ખો પગાર} = \text{માસિક મૂળ પગાર} - \sum \text{ચાલુ મહિનાનો બાકી ઉપાડ}$$
3. **ઓટો કેરી-ફોરવર્ડ:** જો કારીગરે પગાર કરતા વધુ ઉપાડ લીધો હોય, તો વધારાની રકમ આપમેળે આવતા મહિનામાં ફોરવર્ડ થાય છે.
4. **WhatsApp રસીદ & ઓડિટ લૉગ:** આદરણીય માનવાચક સંબોધન (*"नमस्ते [નામ] જી,"*) સાથે કંપનીનું હેડર-ફૂટર અને SQLite ઓડિટ લૉગ.

---

# ભાગ ૨: આવક અને ખર્ચ (Income vs Expense) સંપૂર્ણ નાણાકીય એન્જિન

```
+-----------------------------------------------------------------------------------+
|                           FACTORY FINANCIAL ENGINE                                |
+-----------------------------------------------------------------------------------+
|  [+ ગ્રાહક જોબવર્ક બિલિંગ (Total Invoiced Revenue)]                              |
|  [-] કાચો માલ ખરીદી પડતર (Raw Material Cost Inward)                               |
|  [-] કારીગરોનો કુલ માસિક પગાર (Total Employee Salaries)                          |
|  [-] કારખાના તમામ સામાન્ય ખર્ચ (Factory Operating Expenses)                       |
|  ===============================================================================  |
|  = ચોખ્ખો કારખાના નફો (NET FACTORY OPERATING PROFIT)                              |
+-----------------------------------------------------------------------------------+
|                                                                                   |
|  [+ ગ્રાહકો પાસેથી ખરેખર જમા આવેલી રોકડ (Total Customer Cash Received)]           |
|  [-] વેપારીઓને ચૂકવેલી રોકડ રકમ (Total Supplier Payments Paid)                    |
|  [-] કારીગરોને આપેલ ચાલુ ઉપાડ રોકડ (Employee Advances Paid)                       |
|  [-] રોકડેથી ચૂકવેલા દૈનિક ખર્ચાઓ (Direct Expenses Paid)                          |
|  ===============================================================================  |
|  = હાથ પર રહેતી ચોખ્ખી રોકડ સિલક (NET CASH-IN-HAND BALANCE)                       |
+-----------------------------------------------------------------------------------+
```

### લાઈવ નાણાકીય ગણતરીના સૂત્રો:
1. **ચોખ્ખો નફો (Net Operating Profit):**  
   $$\text{Net Profit} = \text{Total Customer Invoices} - (\text{Material Purchases} + \text{Base Payroll} + \text{Factory Expenses})$$
2. **હાથ પર ચોખ્ખી રોકડ સિલક (Cash In Hand):**  
   $$\text{Cash Balance} = \text{Customer Cash Received} - (\text{Supplier Payments Paid} + \text{Worker Advances Paid} + \text{Expenses Paid})$$
3. **કુલ ગ્રાહક બાકી ઉઘરાણી (Accounts Receivable):**  
   $$\text{Customer Dues} = \text{Total Billed} - \text{Total Received}$$
4. **કુલ વેપારી બાકી દેવું (Accounts Payable):**  
   $$\text{Supplier Dues} = \text{Total Purchases} - \text{Total Paid to Suppliers}$$

---

# ભાગ ૩: RangeError અને ક્રેશ સુરક્ષા આર્કિટેક્ચર (SafeRangeUtils)

સિસ્ટમમાં કોઈપણ જગ્યાએ ખાલી ટેબલ, ખોટો ઇન્ડેક્સ કે પેજીનેશન ક્રેશ ન થાય તે માટે `SafeRangeUtils` લાગુ કરેલ છે:
- `safeGet(list, index, {fallback})`: ઇન્ડેક્સ આઉટ ઓફ બાઉન્ડ્સ હોય તો પણ ક્રેશ થવા દેતું નથી.
- `safeSublist(list, start, end)`: લિસ્ટની સાઇઝ કરતા મોટી રેન્જ હોય તો આપોઆપ સેફ લિમિટમાં ક્લેમ્પ કરે છે.
- `safePageSlice(list, page, pageSize)`: જો યુઝર ૩જા પેજ પર હોય અને ફિલ્ટર બદલાતા માત્ર ૧ પેજનો ડેટા બચે, તો સિસ્ટમ આપોઆપ પેજ ૧ પર લાવી દે છે.

---

# ભાગ ૪: ભવિષ્યમાં Live Cloud Database માં રૂપાંતર કરવાનો રોડમેપ

હાલમાં સોફ્ટવેર **૧૦૦% ઓફલાઇન SQLite ડેટાબેઝ** પર સંપૂર્ણ ગતિ અને શૂન્ય લેગ સાથે ચાલે છે. જ્યારે ભવિષ્યમાં આ સિસ્ટમને ઓનલાઇન / ક્લાઉડ ડેટાબેઝ (Supabase / PostgreSQL) માં રૂપાંતરિત કરવી હોય, ત્યારે નીચે મુજબ સરળતાથી થઈ શકશે:

```
[Flutter Desktop UI]  --->  [ProductionProvider]  --->  [DatabaseHelper / Repository]
                                                                    │
                                       ┌────────────────────────────┴────────────────────────────┐
                                       ▼                                                         ▼
                             [100% Offline SQLite]                                   [Cloud Supabase / Postgres]
                            (હાલમાં સંપૂર્ણ કાર્યરત)                                  (ભવિષ્યમાં ૧-સ્વિચ પર લાઈવ)
```

1. **Repository Pattern:** `DatabaseHelper` ની તમામ મેથડ્સ પહેલેથી જ મોડેલ ઓબ્જેક્ટ્સ (`CustomerModel`, `CustomerBillModel`, `CustomerOrderModel`, `BankAccountModel`, `SupplierProduct`, `ExpenseModel`, `MaterialItem`, `ProductionRecord`) વાપરે છે.
2. **JSON Sync Engine:** બેકઅપ અને રીસ્ટોરમાં વપરાતું JSON એન્જિન ક્લાઉડ સિંક માટે API પેલોડ તરીકે સીધું જ વાપરી શકાય છે.
3. **ઓફલાઇન-ફર્સ્ટ હાઇબ્રિડ મોડલ:** નેટ જતું રહે તો પણ કારખાનાનું કામ અટકશે નહીં; ડેટા લોકલ સેવ રહેશે અને નેટ આવતા આપોઆપ ક્લાઉડ પર સિંક થશે.

---

# ભાગ ૫: 30 Nov 2026 — નવા પ્રોસેસ ફ્લો (English-Only Data Entry & ERP Upgrades)

1. **Supplier-First Material Purchase & Catalog (`supplier_products`)**:
   - Supplier select kiye bina material purchase save nahi hota; Supplier select karte hi uske registered products 1-click auto-fill ke liye dikhte hain, aur Master Product Name + MM lock rehte hain (`Change` / `Remove` ke saath).
   - Kisi bhi Supplier par click karne se **SupplierDetailScreen** open hoti hai (Registered Products + Total Supply Purchased + Paid/Due).
2. **Party Orders & Design Completion Tracking (`customer_orders`)**:
   - Party card par click karne se **CustomerDetailScreen** open hoti hai jahan Total Order Qty, Completed Designs, Pending/Baki Designs, Invoices aur Receipts manage hote hain.
3. **Production Operator, Frame, Thread Break, Emb Time (`00:00`) & Notes**:
   - Production entry mein `MACHINE OPERATOR` dropdown, `Frame`, `Thread Break`, fixed `00:00` time format aur `Notes` add kiye gaye hain.
4. **Bank & UPI Accounts + Manager Dropdown (`bank_accounts`)**:
   - Alag **Bank & UPI** section se multiple Bank/UPI accounts manage hote hain aur Expenses/Payments mein dropdown se select hote hain; **Paid By** mein Employees ke `MANAGER` list se direct selection hota hai.
5. **Global Keyboard Shortcuts & English-Only Data Entry**:
   - Sabhi data entry dialogs English-only hain aur **`Esc`** (Close) / **`Enter`** (Validate & Save) support karte hain.
