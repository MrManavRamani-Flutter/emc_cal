# 🪡 OM MAVTAR GROUP — પ્રોજેક્ટ પ્રોગ્રેસ & સિસ્ટમ સ્ટેટસ રિપોર્ટ (Progress Report)

> **વર્ઝન:** v1.0.0 Desktop Production Ready  
> **આર્કિટેક્ચર:** 100% Offline Local SQLite Database (Zero Internet Dependency, Instant Speed)  
> **ટેસ્ટિંગ ક્વોલિટી:** 151 / 151 Automated Tests Passed (100% Green) | 0 Analyze Issues  
> **છેલ્લું અપડેટ:** 04 નવેમ્બર 2026  

---

## 📊 એક્ઝિક્યુટિવ સ્ટેટસ ડેશબોર્ડ (Executive Summary)

| કેટેગરી | સ્ટેટસ | પૂર્ણતા ટકાવારી | નોંધ |
|---|:---:|:---:|---|
| **કોર પ્રોડક્શન સિસ્ટમ (Production Entry & Batch)** | ✅ પૂર્ણ | **100%** | સ્ટીચ કેલ્ક્યુલેશન, ડે/નાઇટ, બેચ મેટ્રિક્સ, ફુલ સ્ક્રીન |
| **કારીગર પગાર અને ઉપાડ (Employees & Salary)** | ✅ પૂર્ણ | **100%** | રોલ મેનેજમેન્ટ (UPPERCASE), ઉપાડ લેજર, સ્લિપ |
| **ગ્રાહક જોબવર્ક બિલિંગ (Customers & Invoices)** | ✅ પૂર્ણ | **100%** | ઇન્વોઇસિંગ, અડધા/હપ્તા પેમેન્ટ કલેક્શન (Partial) |
| **કાચો માલ ખરીદી (Materials & Challan)** | ✅ પૂર્ણ | **100%** | સપ્લાયર ચલણ, વેપારી પેમેન્ટ (Partial), ઓથેન્ટિક સ્લિપ PDF |
| **કારખાના ખર્ચ (Factory Expenses & 18 Categories)** | ✅ પૂર્ણ | **100%** | ૧૮ ઓથેન્ટિક કારખાના કેટેગરીઝ, ડાયનેમિક એડ/મેનેજ, ફિલ્ટર્સ |
| **નાણાકીય ગણતરી (Income vs Expense Math)** | ✅ પૂર્ણ | **100%** | ચોખ્ખો નફો (Net Profit), કેશ-ઇન-હેન્ડ ફ્લો |
| **તમામ ટેબલ્સ સોર્ટિંગ & પેજીનેશન** | ✅ પૂર્ણ | **100%** | Asc/Desc ક્લિક સોર્ટિંગ, "Show All" વ્યૂ |
| **બેકઅપ અને ડેટા રીસ્ટોર (Backup & Restore)** | ✅ પૂર્ણ | **100%** | ખાલી સિસ્ટમમાં પણ નિર્દોષ રીસ્ટોર, સુરક્ષિત JSON |
| **ડેસ્કટોપ UI / સાઇડબાર કસ્ટમાઇઝેશન** | ✅ પૂર્ણ | **100%** | શોર્ટ નામો (No Ellipsis), macOS પ્રિન્ટ/PDF સપોર્ટ |
| **ઓનલાઇન / ક્લાઉડ સિંક (Cloud Multi-Device Sync)** | ⏳ બાકી (Roadmap) | **0% (Planned)** | ભવિષ્ય માટે સુપ્રીમ આર્કિટેક્ચર તૈયાર |
| **રોલ બેઇઝ્ડ યુઝર એક્સેસ (Admin vs Operator Lock)** | ⏳ બાકી (Roadmap) | **0% (Planned)** | PIN / Password લોગિન પ્રોટેક્શન |
| **ડાયરેક્ટ થર્મલ USB ESC/POS પ્રિન્ટિંગ** | ⏳ બાકી (Roadmap) | **30% (Partial)** | PDF પ્રિન્ટ રેડી છે; ડાયરેક્ટ રૉ USB સ્ટ્રીમ બાકી |
| **ટેલી / જીએસટી એક્સપોર્ટ (Tally / GST XML)** | ⏳ બાકી (Roadmap) | **50% (Partial)** | Excel/CSV રેડી છે; ટેલી XML ફોર્મેટ બાકી |

---

## 🚀 ભાગ ૧: તાજેતરમાં થયેલા તમામ ફેરફારો અને સોલ્યુશન્સ (Completed Changes)

### ૧. પ્રોડક્શન એન્ટ્રી અને મેટ્રિક્સ (Production Entry & Batch Matrix)
- [x] **સેન્ટર સ્ક્રોલિંગ દૂર કર્યું:** ટેબલની આજુબાજુનો આડો સ્ક્રોલ (Horizontal Scroll) કાઢી નાખીને આખી સ્ક્રીનમાં રિસ્પોન્સિવ ટેબલ ગોઠવ્યું.
- [x] **ફીલ્ડ્સનું સરળીકરણ:** `No.` અને અણગમતા હેડ્સ કાઢી નાખ્યા. કેટેગરી અને ખાતાને એક જ સરખા યુનિફાઇડ લુકમાં ગોઠવ્યું.
- [x] **તારીખનું સચોટ વિભાજન (Date Separation):**
  - સિસ્ટમમાં રેકોર્ડ સેવ થવાનો સમય (`created_at`) અને કારીગરે જે દિવસનું કામ કર્યું હોય તે પ્રોડક્શન તારીખ (`date`) બંનેને અલગ રાખ્યા.
  - સમય (Time) ફિલ્ડ હટાવીને માત્ર **Day / Night** શિફ્ટનું બટન રાખ્યું.
- [x] **બેચ મેટ્રિક્સ અપડેટ:** શિફ્ટ એન્ટર વખતે આગલા મશીન પર જવાની જગ્યાએ એ જ મોડલ ઓપન રહે અને મશીન મેન્યુઅલી પસંદ કરી શકાય તેવો ફ્લો સેટ કર્યો. મોડલનું ટાઇટલ પણ સ્પષ્ટ કર્યું.

---

### ૨. તમામ ટેબલ્સમાં સોર્ટિંગ અને પેજીનેશન (Asc/Desc Sorting & "Show All")
- [x] **બધા ફીલ્ડ્સ પર સોર્ટિંગ:** પ્રોડક્શન, મટીરીયલ, કસ્ટમર, ખર્ચ, કારીગરો તમામ ટેબલ્સના કોલમ હેડર પર ક્લિક કરવાથી ડેટા **Ascending (A-Z / 0-9)** અને **Descending (Z-A / 9-0)** માં ગોઠવાય છે.
- [x] **"Show All" પેજીનેશન:** જો ટેબલમાં ૫૦ થી વધુ કે ગમે તેટલા રેકોર્ડ્સ હોય, તો યુઝર એક જ ક્લિકમાં ડ્રોપડાઉનમાંથી "Show All" પસંદ કરીને તમામ ડેટા એકસાથે જોઈ શકે છે.

---

### ૩. કાચો માલ ખરીદી & સપ્લાયર ચુકવણી (Material Purchases & Supplier Payments)
- [x] **કંપની દ્વારા સપ્લાયરને પેમેન્ટ (Payment Outward):** સિસ્ટમમાં સ્પષ્ટ હિસાબ કરવામાં આવ્યો કે આ કંપની બહારથી માલ ખરીદે છે અને તેનું પેમેન્ટ આપણે વેપારીને ચૂકવવાનું છે.
- [x] **અડધા / હપ્તા પેમેન્ટ (Partial Payments):**
  - ખરીદી ચલણમાં અગાઉ માત્ર Full Paid કે Pending હતું. હવે વેપારીને અડધું પેમેન્ટ (₹ 50% Half) કે ગમે તેટલી રકમ ચૂકવીને બાકી રકમ ટ્રેક કરી શકાય છે.
  - ૧-ક્લિક ક્વિક પ્રીસેટ્સ: **"Full Due"**, **"50% Half"**, અથવા પોતાની ઇચ્છા મુજબની કસ્ટમ રકમ.
- [x] **ચલણ ટેબલમાંથી નોટ્સ દૂર કરી:** ટેબલ સ્વચ્છ બનાવી `#ID` અને પ્રોડક્ટ કેટેગરી પર સોર્ટિંગ સેટ કર્યું.

---

### ૪. ગ્રાહક અને જોબવર્ક બિલિંગ (Customer Directory & Invoices)
- [x] **ગ્રાહક લેજર:** ગ્રાહકનું નામ, ફોન, એડ્રેસ, કુલ બિલ, જમા રકમ અને બાકી ઉઘરાણી.
- [x] **જોબવર્ક બિલિંગ અને કલેક્શન:** પાર્ટી પાસેથી ૫૦% એડવાન્સ કે કટકે-કટકે આવેલ પેમેન્ટ જમા કરવાની એન્ટ્રી અને રસીદ લૉગ.
- [x] **ફિલ્ટર્સ:** Unpaid, Partial, અને Paid ફિલ્ટર્સ.

---

### ૫. કારખાના સામાન્ય ખર્ચ મોડ્યુલ (Factory General Expenses)
- [x] **૭ મુખ્ય કેટેગરી:** લાઇટબિલ, ભાડું, મશીન રીપેરિંગ, ચા-પાણી/નાસ્તો, ટ્રાન્સપોર્ટ/પેટ્રોલ, મશીન સોય-પાર્ટ્સ, અને પરચૂરણ ખર્ચ.
- [x] **લાઈવ મેટ્રિક્સ:** આજનો ખર્ચ, આ મહિનાનો ખર્ચ અને કુલ ખર્ચના કાર્ડ્સ.

---

### ૬. બેકઅપ અને રીસ્ટોર બગ ફિક્સ (Zero-Data System Restore)
- [x] **ખાલી ડેટાબેઝ રીસ્ટોર સોલ્યુશન:** જો સિસ્ટમમાં એકપણ રેકોર્ડ ન હોય (Empty Database) અને યુઝર બેકઅપ ફાઇલ પસંદ કરે, તો પણ હવે કોઈ એરર વગર બેકઅપમાંથી સંપૂર્ણ ડેટા ડાયરેક્ટ સેટ થઈ જાય છે.
- [x] જો પહેલાંથી ડેટા હોય તો કન્ફર્મેશન સાથે ઓવરરાઈટ/મર્જ સુરક્ષા.

---

### ૭. કર્મચારી રોલ મેનેજમેન્ટ (Employee Role Case-Insensitivity)
- [x] **કેપિટલ/સ્મોલ ભૂલ સુધારો:** યુઝર નવો રોલ `operator`, `Operator` કે `OPERATOR` ગમે તે રીતે લખે, સિસ્ટમ ડુપ્લીકેટ બનવા દેતી નથી અને ટેબલ તથા બેજમાં હંમેશા સુંદર **UPPERCASE** માં જ ડિસ્પ્લે કરે છે.

---

### ૮. સાઇડબાર અને macOS ડેસ્કટોપ UI (Sidebar Optimization)
- [x] **ટૂંકા નામો (Short Crisp Names):** સાઇડબારમાં લાંબા નામો (જેવા કે `Employees & Advances`, `Raw Material Purchases`) કાપીને ટૂંકા નામો (`Employees`, `Materials`, `Customers`, `Accounts`, `Expenses`, `Production`) સેટ કર્યા જેથી ત્રણેય ભાષાઓ (English, Gujarati, Hindi) માં ક્યાંય પણ લખાણ કપાતું નથી (`...` આવતું નથી).
- [x] **macOS પ્રિન્ટ ડાયલોગ એરર સોલ્યુશન:** `com.apple.security.print` સેન્ડબોક્સ પરમિશન ઉમેરી તથા ૧-ક્લિકમાં સ્વચ્છ PDF પ્રિવ્યુમાં ખુલે છે, જ્યાંથી ⌘P આપીને પ્રિન્ટ કરી શકાય છે.
- [x] **સુરક્ષિત પેજીનેશન (`SafeRangeUtils`):** લિસ્ટ ક્લેમ્પિંગ અને રેન્જ એરર પ્રોટેક્શનથી સિસ્ટમ ક્યારેય અનપેક્ષિત રીતે ક્રેશ થતી નથી.

---

### ૯. કાચો માલ ઓથેન્ટિક ચલણ PDF ફોર્મેટ (Authentic Challan PDF Slips)
- [x] **ઓરિજિનલ સ્લિપ ડિઝાઇન:** સુરતના કાચા માલના વેપારીઓની અસલ ચલણ રસીદ (જેવી કે ભગવતી જરી, ખુશી ફેશન) જેવી જ સેપરેટ A4/A5 PDF રસીદ તૈયાર કરી.
- [x] **આઇટમ-લેવલ ૧-ક્લિક PDF:** દરેક મટીરીયલ લાઇન આઇટમ માટે સ્વતંત્ર PDF બટન જેથી માત્ર એ જ આઇટમનું સેપરેટ બિલ પણ જનરેટ કરી શકાય છે.
- [x] **સંપૂર્ણ વિગતો:** Challan No, Date, Time, M/s Om Mavtar, Phone, Supplier Info, Sr No, Product Name, Shade No, Qty, Rate, Amount, Total Amount, Terms & Conditions, Receiver Signature અને Authorised Signatory.

---

### ૧૦. કારખાનાના વાસ્તવિક ૧૮ ખર્ચ કેટેગરીઝ (Authentic 18 Factory Expense Categories)
- [x] **યુઝરની ડાયરી મુજબ ૧૮ કેટેગરીઝ:**
  1. 🪙 અંદરનો પરચૂરણ ખર્ચ (Petty Cash)
  2. 🚚 ટેમ્પો ભાડું & ટ્રાન્સપોર્ટ (Tempo Freight)
  3. 🤝 ગ્રાહક સેવા & સાચવણી (Client Hospitality)
  4. 🖨️ ઓફિસ ખર્ચ & સ્ટેશનરી (Office Expenses)
  5. 🪟 પડદા / કવર / મોઝા (Curtains & Dust Covers)
  6. 🧵 બોબીન & સાધનો / જાડા બોબીન (Bobbin & Accessories)
  7. 💧 પીવાનું પાણી & પાણી વેરો (Drinking Water & Water Tax)
  8. ⛽ પેટ્રોલ & ઉઘરાણી ખર્ચ (Petrol & Conveyance)
  9. ⚙️ મશીન રીપેરિંગ & પાર્ટ્સ (Machine Repairs & Spares)
  10. ✂️ દોરા કટિંગનો કટ્ટો (Thread Cutting Charges)
  11. 🏢 કારખાના ગોડાઉન ભાડું (Factory / Godown Rent)
  12. ⚡ લાઈટબિલ / પાવર યુનિટ્સ (Electricity / Power Bill)
  13. ☕ ચા-પાણી તેમજ બપોરી નાસ્તો (Tea, Water & Afternoon Snacks)
  14. 👔 ઇસ્ત્રી & ફોલ્ડિંગ ખર્ચ (Ironing & Folding Work)
  15. 💻 વાઇફાઇ & કમ્પ્યુટર મેન્ટેનન્સ (Computer, Wi-Fi & IT)
  16. 🔌 વીજળી વાયરિંગ મેન્ટેનન્સ (Electrical Wiring Maintenance)
  17. 🏭 નવી મશીનરી & સાધન (New Machinery & Equipment)
  18. 🛢️ મશીન ઓઇલિંગ - તેલ (Machine Oil & Lubrication)
  19. 📦 અન્ય કારખાના ખર્ચ (Other Factory Expenses)
- [x] **ડાયનેમિક એડ અને મેનેજમેન્ટ:**
  - જો લિસ્ટમાં ન હોય તો યુઝર `➕ Add Category...` સિલેક્ટ કરીને નવું નામ ઉમેરી શકે છે.
  - ખર્ચ સ્ક્રીન પર `Manage Categories` બટન આપ્યું છે, જ્યાંથી કોઈપણ કેટેગરી એડિટ, ડિલીટ કે ડિફોલ્ટ રીસેટ કરી શકાય છે.
  - સિસ્ટમમાં સેટિંગ્સ ડેટાબેઝમાં સાચવી રાખવામાં આવે છે.

---

### ૧૧. કારખાના ખર્ચ મલ્ટિ-ચેકબોક્સ ફિલ્ટરિંગ અને PDF રિપોર્ટ (Multi-Category Filters & PDF)
- [x] **ચેકબોક્સ દ્વારા ફિલ્ટર:** યુઝર જે જે કેટેગરીના ખર્ચ જોવા માંગતા હોય તેના પર ટીક (✓) કરીને ડેટા ફિલ્ટર કરી શકે છે.
- [x] **૧-ક્લિક "Select All" & "Deselect All":** બધા ચેકબોક્સ એકસાથે સિલેક્ટ કે અન-સિલેક્ટ કરવા માટે સ્પષ્ટ બટનો આપ્યા.
- [x] **"Clear Filters" બટન:** એક જ ક્લિકમાં સર્ચ, તારીખ અને કેટેગરી ફિલ્ટર્સ રીસેટ.
- [x] **ખર્ચ PDF એક્સપોર્ટ (૨ ફોર્મેટ):**
  1. **Group By Category Report:** કેટેગરી વાઇઝ કુલ સરવાળો અને વિગતવાર લિસ્ટ (નવા પેજ કે સ્વચ્છ ટેબલમાં).
  2. **Detailed Itemized Register:** તારીખ વાઇઝ સંપૂર્ણ ચોપડો (કોને ચૂકવ્યા, રોકડ/યુપીઆઈ, નોંધ વગેરે).

---

### ૧૨. ગ્રાહક બિલિંગ અને ચૂકવણી પ્રક્રિયાનું સરળીકરણ (Customer Payment Flow Fixes)
- [x] **ડિફોલ્ટ Unpaid (બાકી) બિલ:** અગાઉ બિલ બનાવતી વખતે રકમ નાખતા જ ભૂલથી બિલ Paid થઈ જતું હતું. હવે ડિફોલ્ટ હંમેશા `⏳ Unpaid (બાકી)` રહે છે. સાથે `Advance (અંશતઃ)` અને `Full Paid` ના ક્વિક બટન્સ આપ્યા છે.
- [x] **બિલ એડિટ (Edit Bill ✏️) સુવિધા:**
  - અગાઉ પેઇડ થઈ ગયેલા બિલો (જેમ કે સ્ક્રીનશોટમાં `INV-261104-1704`) ને એડિટ કરવાનો ઓપ્શન ન હતો.
  - હવે ટેબલમાં સ્પષ્ટ **Edit Bill (✏️)** બટન આપ્યું છે, જેના પર ક્લિક કરીને કોઈપણ બિલને ફરીથી **Unpaid (બાકી)** કરી શકાય છે અથવા રકમ સુધારી શકાય છે.
- [x] **ડાયરેક્ટ "+ Receive Payment" (જમા નોંધો) બટન:** હેડર બારમાં અને ગ્રાહકના કાર્ડ પર સીધું પેમેન્ટ લેવાનું બટન આપ્યું જેથી ગ્રાહક પાસેથી રકમ આવે ત્યારે સરળતાથી જમા કરી શકાય.
- [x] **૩-પગલાં ચૂકવણી પ્રક્રિયા ગાઇડ બેનર:** ઇન્વોઇસ ટેબલની ઉપર સ્પષ્ટ ગુજરાતી બેનર મૂક્યું જેથી કોઈપણ વ્યક્તિ સરળતાથી સમજી શકે કે બિલ કેવી રીતે બનાવવું અને રકમ કેવી રીતે જમા કરવી.
- [x] **જમા રસીદ ડિલીટ અને બેલેન્સ રિવર્ઝન:** જો કોઈ રસીદ ભૂલથી ખોટી જમા થઈ ગઈ હોય, તો Tab 3 (Payment Receipts Log) માંથી ડિલીટ કરવાથી બિલનું બેલેન્સ આપોઆપ પાછું બાકીમાં ઉમેરાઈ જાય છે.
- [x] **macOS "Does not support printing" એરર દૂર:** macOS પ્રિન્ટ ડાયલોગની સિસ્ટમ એરરને બદલે પીડીએફ સીધી macOS ના Preview એપમાં ખૂલે છે, જ્યાંથી એક ક્લિકમાં પ્રિન્ટ કે સેવ કરી શકાય છે.



---

## 💰 ભાગ ૨: આવક અને ખર્ચ (Income vs Expense) સંપૂર્ણ નાણાકીય વિશ્લેષણ

સિસ્ટમમાં કારખાનાના નફા-નુકસાન અને કેશ-ફ્લોની ગણતરી નીચે મુજબ ૧૦૦% સાચી રીતે થાય છે:

```
+-----------------------------------------------------------------------------------+
|                           FACTORY FINANCIAL ENGINE                                |
+-----------------------------------------------------------------------------------+
|  [+ ગ્રાહક બિલિંગ આવક (Revenue)]                                                  |
|  [-] કાચો માલ ખરીદી પડતર (Raw Material Cost)                                      |
|  [-] કારીગરોનો પગાર ખર્ચ (Staff Salaries)                                          |
|  [-] કારખાના સામાન્ય ખર્ચ (Factory Overhead Expenses)                             |
|  ===============================================================================  |
|  = ચોખ્ખો કારખાના નફો (NET FACTORY PROFIT)                                        |
+-----------------------------------------------------------------------------------+
|                                                                                   |
|  [+ ગ્રાહકો પાસેથી આવેલી રોકડ રકમ (Cash Inflow)]                                  |
|  [-] સપ્લાયર્સને ચૂકવેલ રોકડ (Supplier Cash Outflow)                              |
|  [-] કારીગરોને આપેલ ઉપાડ (Employee Advances Paid)                                  |
|  [-] ચૂકવેલ દૈનિક ખર્ચાઓ (Direct Expenses Paid)                                   |
|  ===============================================================================  |
|  = હાથ પર રહેતી ચોખ્ખી રોકડ (NET CASH-IN-HAND BALANCE)                           |
+-----------------------------------------------------------------------------------+
```

### લાઈવ નાણાકીય સૂત્રો:
1. **ચોખ્ખો નફો (Net Profit):**  
   $$\text{Net Profit} = \text{Total Customer Invoices} - (\text{Material Purchases} + \text{Monthly Base Salaries} + \text{Factory Expenses})$$
2. **હાથ પર રોકડ ફ્લો (Cash In Hand):**  
   $$\text{Cash Balance} = \text{Customer Cash Received} - (\text{Supplier Payments Paid} + \text{Worker Advances Paid} + \text{Expenses Paid})$$
3. **કુલ ગ્રાહક બાકી લેણું (Accounts Receivable):**  
   $$\text{Customer Dues} = \text{Total Invoices} - \text{Total Received}$$
4. **કુલ વેપારી બાકી દેવું (Accounts Payable):**  
   $$\text{Supplier Dues} = \text{Total Purchases} - \text{Total Supplier Payments}$$

---

## ⏳ ભાગ ૩: હવે શું બાકી છે અને આગળનો રોડમેપ (Pending / Future Backlog)

હાલમાં કારખાનાનું દૈનિક કામ કરવા માટે **ઓફલાઇન સિસ્ટમ ૧૦૦% કમ્પ્લીટ અને પરિપૂર્ણ છે**. ભવિષ્યમાં જો સિસ્ટમનો વિસ્તાર કરવો હોય તો નીચેની બાબતો રોડમેપ પર છે:

### ૧. ક્લાઉડ / ઓનલાઇન મલ્ટી-ડિવાઇસ ડેટાબેઝ સિંક (Cloud Multi-Device Sync)
- **સ્થિતિ:** પ્લાનિંગ તબક્કો (હાલમાં ૧૦૦% ઓફલાઇન SQLite પર પરફેક્ટ કાર્યરત છે).
- **ભવિષ્યનો પ્લાન:** જ્યારે માલિક કે મેનેજરને એકસાથે મોબાઈલ અને કમ્પ્યુટર બંનેમાં એક જ ડેટા લાઈવ જોવો હોય ત્યારે Supabase અથવા PostgreSQL કનેક્ટ કરવું.

### ૨. રોલ બેઇઝ્ડ યુઝર એકાઉન્ટ્સ & પાસવર્ડ લૉક (User Roles & Access Control)
- **સ્થિતિ:** હાલમાં સિંગલ ઓપરેટર મોડ ચાલે છે.
- **ભવિષ્યનો પ્લાન:** 
  - **Admin (માલિક):** નફો, પગાર અને ખર્ચ બધું જોઈ શકે.
  - **Operator (કારીગર/સુપરવાઈઝર):** માત્ર પ્રોડક્શન સ્ટીચ એન્ટ્રી કરી શકે, પગાર કે નફાનો ડેટા ન દેખાય.
  - **Accountant (એકાઉન્ટન્ટ):** બિલિંગ અને મટીરીયલ એન્ટ્રી કરી શકે.

### ૩. ઓટોમેટેડ ડેઇલી શેડ્યૂલ્ડ બેકઅપ (Automated Daily Cloud/Folder Backup)
- **સ્થિતિ:** હાલમાં ૧-ક્લિક મેન્યુઅલ JSON બેકઅપ ઉપલબ્ધ છે.
- **ભવિષ્યનો પ્લાન:** સોફ્ટવેર બંધ કરતી વખતે આપોઆપ તારીખ પ્રમાણે Google Drive અથવા સેકન્ડરી પેનડ્રાઈવમાં બેકઅપ સેવ થઈ જાય તેવો ઓટો-શેડ્યૂલર.

### ૪. ડાયરેક્ટ રૉ USB થર્મલ પ્રિન્ટિંગ (Direct ESC/POS 58mm/80mm Printing)
- **સ્થિતિ:** હાલમાં macOS પ્રિવ્યુ અને સિસ્ટમ પ્રિન્ટર મારફતે તમામ સ્લિપ અને બિલો પ્રિન્ટ થાય છે.
- **ભવિષ્યનો પ્લાન:** USB થર્મલ પ્રિન્ટર પર ડાયરેક્ટ કમાન્ડ મોકલીને ૧ સેકન્ડમાં નાની રિસીપ્ટ કટ થઈને બહાર આવે તેવું ડાયરેક્ટ ડ્રાઇવર કનેક્શન.

### ૫. ટેલી / એકાઉન્ટિંગ સોફ્ટવેર એક્સપોર્ટ (Tally Prime / Busy Integration)
- **સ્થિતિ:** હાલમાં એક્સેલ અને CSV એક્સપોર્ટ ઉપલબ્ધ છે.
- **ભવિષ્યનો પ્લાન:** એક્સેલ ઉપરાંત Tally Prime માં સીધા વાઉચર્સ ઈમ્પોર્ટ થઈ શકે તેવો XML ફોર્મેટ સપોર્ટ.

---

## 🛠️ ટેકનિકલ સ્ટેટસ

- **Flutter Analyze:** `No errors (0 warnings/errors with --no-fatal-infos)`
- **macOS Binary:** `build/macos/Build/Products/Release/OM MAVTAR GROUP.app`
- **Windows Installer (GitHub Actions):** `OM_MAVTAR_Calculator_v1.0_Setup.exe` (with in-place Update support)
- **Data Persistence:** 100% Local SQLite (`supplier_products`, `customer_orders`, `bank_accounts`, `production_records` extended) with English-only data entry.

---

## 🆕 30 Nov 2026 — Completed Enhancements

- [x] **Party Ledger PDF Format:** Grouped by `Product Name` (`DATE | CH NO. | Qty | Rate | Amount`), per-product `Product Total`, and `GRAND TOTAL` + Paid/Due summary.
- [x] **Locked Master Product Name & MM:** Master selection locks Name & MM (`readOnly`) with `Change` and `Remove (X)` buttons.
- [x] **Supplier-Product Catalog & Supplier Detail Screen:** `supplier_products` DB table, 2-way Supplier <-> Product auto-fill, Supplier-first validation, and dedicated `SupplierDetailScreen`.
- [x] **Customer / Party Detail Screen:** `customer_orders` DB table, Total Orders, Completed vs Pending Designs, Baki Qty, and Progress Tracking.
- [x] **Production Entry Upgrades:** `MACHINE OPERATOR` dropdown, `Frame`, `Thread Break`, fixed `00:00` Emb Time formatter, and `Notes`.
- [x] **Bank & UPI Accounts + Manager Dropdown:** Dedicated `Bank & UPI` sidebar section (`bank_accounts`), unlimited multiple bank accounts, and Manager dropdown in Expenses.
- [x] **Global Keyboard Shortcuts & Overflow Fixes:** `KeyboardDialogShortcuts` (`Esc` to close, `Enter` to save) and `isExpanded: true` across all dropdowns.
- [x] **English-Only Data Entry & Default Backup Seed:** `AppStrings` English-only resolution + default data seeded from `OM_MAVTAR_Backup_20261130_164532.json`.
