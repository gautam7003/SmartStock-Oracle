import streamlit as st
import oracledb
import pandas as pd
from datetime import datetime

# Page configuration
st.set_page_config(
    page_title="SmartStock - Oracle Inventory System",
    page_icon="📦",
    layout="wide",
    initial_sidebar_state="expanded"
)

# Custom CSS for modern styling
st.markdown("""
<style>
    .main-header {
        font-size: 2.2rem;
        font-weight: 700;
        color: #1E3A8A;
        margin-bottom: 0px;
    }
    .sub-header {
        font-size: 1.05rem;
        color: #4B5563;
        margin-bottom: 25px;
    }
    .metric-card {
        background-color: #F8FAFC;
        border: 1px solid #E2E8F0;
        border-radius: 10px;
        padding: 18px;
        box-shadow: 0 1px 3px rgba(0,0,0,0.05);
    }
    .badge-critical {
        background-color: #FEE2E2;
        color: #991B1B;
        padding: 4px 8px;
        border-radius: 6px;
        font-weight: 600;
    }
    .badge-warning {
        background-color: #FEF3C7;
        color: #92400E;
        padding: 4px 8px;
        border-radius: 6px;
        font-weight: 600;
    }
    .badge-success {
        background-color: #D1FAE5;
        color: #065F46;
        padding: 4px 8px;
        border-radius: 6px;
        font-weight: 600;
    }
</style>
""", unsafe_allow_html=True)

# Database Connection Helper
def get_db_connection():
    return oracledb.connect(
        user="smartstock_admin",
        password="SmartStock2026#",
        host="localhost",
        port=1521,
        service_name="FREEPDB1"
    )

def execute_query(query, params=None):
    with get_db_connection() as conn:
        with conn.cursor() as cursor:
            if params:
                cursor.execute(query, params)
            else:
                cursor.execute(query)
            columns = [col[0] for col in cursor.description]
            data = cursor.fetchall()
            return pd.DataFrame(data, columns=columns)

# Sidebar Navigation
st.sidebar.title("📦 SmartStock")
st.sidebar.caption("Oracle 23ai Live Connected")
page = st.sidebar.radio(
    "Navigation Menu",
    [
        "📊 Dashboard Overview",
        "📦 Products & Live Inventory",
        "🛒 Record New Sale",
        "📥 Record Purchase Order",
        "⚠️ Low-Stock Restock Alerts",
        "📜 Stock Movements Audit"
    ]
)

st.sidebar.markdown("---")
st.sidebar.markdown("""
**Database Details:**
- **Host:** `localhost:1521`
- **PDB:** `FREEPDB1`
- **Schema:** `smartstock_admin`
- **Engine:** Oracle Database 23ai Free
""")

# ==============================================================================
# PAGE 1: DASHBOARD OVERVIEW
# ==============================================================================
if page == "📊 Dashboard Overview":
    st.markdown('<p class="main-header">SmartStock Inventory Dashboard</p>', unsafe_allow_html=True)
    st.markdown('<p class="sub-header">Live executive metrics computed directly from Oracle Database 23ai</p>', unsafe_allow_html=True)

    # Top KPI metrics
    col1, col2, col3, col4 = st.columns(4)

    with get_db_connection() as conn:
        with conn.cursor() as cur:
            # 1. Total Products
            cur.execute("SELECT COUNT(*) FROM PRODUCTS")
            total_prods = cur.fetchone()[0]

            # 2. Total Retail Value
            cur.execute("SELECT PKG_SMARTSTOCK.GET_TOTAL_STOCK_VALUE('RETAIL') FROM DUAL")
            total_val = cur.fetchone()[0] or 0

            # 3. Low stock count
            cur.execute("SELECT COUNT(*) FROM VW_LOW_STOCK_PRODUCTS")
            low_stock_count = cur.fetchone()[0]

            # 4. Total Sales Invoices
            cur.execute("SELECT COUNT(*), NVL(SUM(TOTAL_AMOUNT), 0) FROM SALES")
            row = cur.fetchone()
            total_sales_count, total_sales_rev = row[0], row[1]

    col1.metric("Catalog Products", f"{total_prods}")
    col2.metric("Warehouse Retail Value", f"₹{total_val:,.2f}")
    col3.metric("Reorder Alerts", f"{low_stock_count}", delta=f"-{low_stock_count}" if low_stock_count > 0 else "0", delta_color="inverse")
    col4.metric("Lifetime Sales Revenue", f"₹{total_sales_rev:,.2f}")

    st.markdown("---")

    col_left, col_right = st.columns([1.2, 1])

    with col_left:
        st.subheader("Category Performance Breakdown")
        df_cat = execute_query("""
            SELECT CATEGORY_NAME, TOTAL_UNITS_SOLD, GROSS_CATEGORY_REVENUE, PROFIT_MARGIN_PCT 
            FROM VW_CATEGORY_PERFORMANCE 
            ORDER BY GROSS_CATEGORY_REVENUE DESC
        """)
        st.dataframe(
            df_cat.style.format({
                "GROSS_CATEGORY_REVENUE": "₹{:,.2f}",
                "PROFIT_MARGIN_PCT": "{:.1f}%",
                "TOTAL_UNITS_SOLD": "{:,}"
            }),
            use_container_width=True,
            hide_index=True
        )

    with col_right:
        st.subheader("Top 5 Revenue Generating Products")
        df_top5 = execute_query("""
            SELECT 
                ROW_NUMBER() OVER (ORDER BY SUM(si.quantity) DESC) AS RANK,
                p.PRODUCT_NAME,
                SUM(si.quantity) AS UNITS_SOLD,
                ROUND(SUM(si.subtotal), 2) AS REVENUE
            FROM SALES_ITEMS si
            JOIN PRODUCTS p ON si.PRODUCT_ID = p.PRODUCT_ID
            GROUP BY p.PRODUCT_NAME
            FETCH FIRST 5 ROWS ONLY
        """)
        st.dataframe(
            df_top5.style.format({
                "REVENUE": "₹{:,.2f}",
                "UNITS_SOLD": "{:,}"
            }),
            use_container_width=True,
            hide_index=True
        )

# ==============================================================================
# PAGE 2: PRODUCTS & LIVE INVENTORY (UPDATE LIVE IN ORACLE)
# ==============================================================================
elif page == "📦 Products & Live Inventory":
    st.markdown('<p class="main-header">Products & Live Warehouse Inventory</p>', unsafe_allow_html=True)
    st.markdown('<p class="sub-header">View stock, adjust quantities, update prices, or add new products in Oracle</p>', unsafe_allow_html=True)

    tab_view, tab_edit_stock, tab_edit_price, tab_add = st.tabs([
        "📋 Live Inventory Table",
        "✏️ Direct Stock Reconciliation",
        "💲 Update Product Pricing",
        "➕ Add New Product"
    ])

    with tab_view:
        df_inv = execute_query("""
            SELECT 
                PRODUCT_ID,
                PRODUCT_NAME,
                CATEGORY_NAME,
                QUANTITY_AVAILABLE,
                REORDER_LEVEL,
                UNIT_PRICE,
                UNIT_COST,
                INVENTORY_HEALTH_STATUS
            FROM VW_PRODUCT_INVENTORY
            ORDER BY PRODUCT_ID ASC
        """)
        st.dataframe(
            df_inv.style.format({
                "UNIT_PRICE": "₹{:,.2f}",
                "UNIT_COST": "₹{:,.2f}",
                "QUANTITY_AVAILABLE": "{:,}",
                "REORDER_LEVEL": "{:,}"
            }),
            use_container_width=True,
            hide_index=True
        )

    # 1. Update Stock Quantity in Database
    with tab_edit_stock:
        st.subheader("Physical Inventory Adjustment (Updates `INVENTORY` & logs in `STOCK_MOVEMENTS`)")
        with st.form("form_adjust_stock"):
            # Select Product
            prods = execute_query("SELECT PRODUCT_ID, PRODUCT_NAME, QUANTITY_AVAILABLE FROM VW_PRODUCT_INVENTORY ORDER BY PRODUCT_NAME")
            prod_dict = {f"{r['PRODUCT_NAME']} (ID: {r['PRODUCT_ID']} | Current: {r['QUANTITY_AVAILABLE']})": r['PRODUCT_ID'] for _, r in prods.iterrows()}
            selected_label = st.selectbox("Select Product to Adjust", list(prod_dict.keys()))
            selected_pid = prod_dict[selected_label]

            new_qty = st.number_input("New Physical Stock Count", min_value=0, max_value=10000, value=10, step=1)
            reason = st.text_input("Adjustment Reason", value="Physical warehouse stock audit")

            btn_submit = st.form_submit_button("💾 Save Adjustment to Oracle Database", type="primary")

            if btn_submit:
                try:
                    with get_db_connection() as conn:
                        with conn.cursor() as cur:
                            cur.callproc("UPDATE_STOCK", [selected_pid, new_qty, reason])
                    st.success(f"✅ Successfully updated stock in Oracle Database! Product ID {selected_pid} is now set to {new_qty} units.")
                    st.rerun()
                except Exception as e:
                    st.error(f"Oracle Error: {e}")

    # 2. Update Pricing in Database
    with tab_edit_price:
        st.subheader("Update Product Selling Price & Cost in Oracle")
        with st.form("form_update_price"):
            prods_p = execute_query("SELECT PRODUCT_ID, PRODUCT_NAME, UNIT_PRICE, UNIT_COST FROM PRODUCTS ORDER BY PRODUCT_NAME")
            prod_dict_p = {f"{r['PRODUCT_NAME']} (Current Price: ₹{r['UNIT_PRICE']} | Cost: ₹{r['UNIT_COST']})": (r['PRODUCT_ID'], r['UNIT_PRICE'], r['UNIT_COST']) for _, r in prods_p.iterrows()}
            sel_label_p = st.selectbox("Select Product", list(prod_dict_p.keys()))
            p_id, cur_price, cur_cost = prod_dict_p[sel_label_p]

            c1, c2 = st.columns(2)
            new_p = c1.number_input("New Selling Price (₹)", min_value=1.0, value=float(cur_price), step=50.0)
            new_c = c2.number_input("New Procurement Cost (₹)", min_value=1.0, value=float(cur_cost), step=50.0)

            btn_price = st.form_submit_button("💾 Update Pricing in Oracle", type="primary")
            if btn_price:
                try:
                    with get_db_connection() as conn:
                        with conn.cursor() as cur:
                            cur.callproc("PKG_SMARTSTOCK.UPDATE_PRODUCT_PRICING", [p_id, new_p, new_c])
                    st.success(f"✅ Pricing updated in Oracle Database for Product #{p_id}!")
                    st.rerun()
                except Exception as e:
                    st.error(f"Oracle Error: {e}")

    # 3. Add New Product
    with tab_add:
        st.subheader("Onboard New Product into Oracle Catalog")
        categories_df = execute_query("SELECT CATEGORY_ID, CATEGORY_NAME FROM CATEGORIES ORDER BY CATEGORY_NAME")
        cat_dict = {r['CATEGORY_NAME']: r['CATEGORY_ID'] for _, r in categories_df.iterrows()}

        with st.form("form_add_prod"):
            p_name = st.text_input("Product Title", placeholder="e.g. Wireless Ergonomic Vertical Mouse")
            cat_selected = st.selectbox("Category", list(cat_dict.keys()))
            c1, c2, c3, c4 = st.columns(4)
            u_price = c1.number_input("Retail Price (₹)", min_value=0.0, value=1999.0, step=50.0)
            u_cost = c2.number_input("Unit Cost (₹)", min_value=0.0, value=1200.0, step=50.0)
            reorder = c3.number_input("Reorder Threshold", min_value=1, value=10, step=1)
            init_stock = c4.number_input("Initial On-hand Stock", min_value=0, value=25, step=1)

            btn_add = st.form_submit_button("➕ Create Product & Initialize Inventory in Oracle", type="primary")
            if btn_add:
                if not p_name.strip():
                    st.error("Please provide a valid product name.")
                else:
                    try:
                        with get_db_connection() as conn:
                            with conn.cursor() as cur:
                                new_id_var = cur.var(oracledb.NUMBER)
                                cur.callproc("ADD_PRODUCT", [
                                    p_name.strip(),
                                    cat_dict[cat_selected],
                                    u_price,
                                    u_cost,
                                    reorder,
                                    init_stock,
                                    new_id_var
                                ])
                                created_id = new_id_var.getvalue()
                        st.success(f"✅ Successfully created Product in Oracle with ID #{created_id} and initialized {init_stock} units in INVENTORY!")
                        st.rerun()
                    except Exception as e:
                        st.error(f"Oracle Error: {e}")

# ==============================================================================
# PAGE 3: RECORD SALE (ATOMIC DEDUCTION IN ORACLE)
# ==============================================================================
elif page == "🛒 Record New Sale":
    st.markdown('<p class="main-header">Record Customer Sales Order</p>', unsafe_allow_html=True)
    st.markdown('<p class="sub-header">Executes PL/SQL Stored Procedure <code>RECORD_SALE</code> with live concurrency locking and stock deduction</p>', unsafe_allow_html=True)

    with st.form("form_sale"):
        col1, col2 = st.columns(2)
        cust_name = col1.text_input("Customer Full Name", value="Rahul Gupta")
        payment_method = col2.selectbox("Payment Channel", ["UPI", "CREDIT_CARD", "DEBIT_CARD", "CASH", "BANK_TRANSFER"])

        st.subheader("Select Item to Sell")
        prods_avail = execute_query("SELECT PRODUCT_ID, PRODUCT_NAME, QUANTITY_AVAILABLE, UNIT_PRICE FROM VW_PRODUCT_INVENTORY WHERE QUANTITY_AVAILABLE > 0 ORDER BY PRODUCT_NAME")
        
        if prods_avail.empty:
            st.warning("No products currently have stock available to sell.")
            st.stop()

        prod_options = {f"{r['PRODUCT_NAME']} (Available: {r['QUANTITY_AVAILABLE']} | Price: ₹{r['UNIT_PRICE']:,.2f})": (r['PRODUCT_ID'], r['QUANTITY_AVAILABLE'], r['UNIT_PRICE']) for _, r in prods_avail.iterrows()}
        chosen_opt = st.selectbox("Product", list(prod_options.keys()))
        sel_pid, avail_qty, sel_price = prod_options[chosen_opt]

        qty_to_sell = st.number_input("Quantity to Sell", min_value=1, max_value=int(avail_qty), value=1, step=1)
        subtotal_est = qty_to_sell * sel_price
        st.info(f"**Total Invoice Value:** ₹{subtotal_est:,.2f}")

        submit_sale = st.form_submit_button("💳 Process Sale Transaction (Commit in Oracle)", type="primary")

        if submit_sale:
            try:
                with get_db_connection() as conn:
                    with conn.cursor() as cur:
                        # Construct Oracle User-Defined Object T_ITEM_RECORD and Collection T_ITEM_LIST
                        item_obj_type = conn.gettype("T_ITEM_RECORD")
                        item_list_type = conn.gettype("T_ITEM_LIST")

                        item_rec = item_obj_type.newobject()
                        item_rec.PRODUCT_ID = sel_pid
                        item_rec.QUANTITY = qty_to_sell
                        item_rec.UNIT_RATE = sel_price

                        items_collection = item_list_type.newobject([item_rec])

                        out_sale_id = cur.var(oracledb.NUMBER)
                        out_total = cur.var(oracledb.NUMBER)

                        cur.callproc("RECORD_SALE", [
                            cust_name.strip(),
                            payment_method,
                            items_collection,
                            out_sale_id,
                            out_total
                        ])

                        created_sale_id = int(out_sale_id.getvalue())
                        billed_amount = float(out_total.getvalue())

                st.success(f"🎉 Sale Order **SO #{created_sale_id}** created successfully! Total Billed: ₹{billed_amount:,.2f}. Inventory quantity atomically deducted in Oracle.")
                st.balloons()
            except Exception as e:
                st.error(f"Transaction Rejected by Oracle: {e}")

# ==============================================================================
# PAGE 4: RECORD PURCHASE ORDER (INBOUND RESTOCK)
# ==============================================================================
elif page == "📥 Record Purchase Order":
    st.markdown('<p class="main-header">Inbound Procurement Purchase Order</p>', unsafe_allow_html=True)
    st.markdown('<p class="sub-header">Executes PL/SQL Stored Procedure <code>RECORD_PURCHASE</code> to receive vendor stock</p>', unsafe_allow_html=True)

    with st.form("form_purchase"):
        col1, col2 = st.columns(2)
        sups = execute_query("SELECT SUPPLIER_ID, SUPPLIER_NAME, CITY FROM SUPPLIERS ORDER BY SUPPLIER_NAME")
        sup_dict = {f"{r['SUPPLIER_NAME']} ({r['CITY']})": r['SUPPLIER_ID'] for _, r in sups.iterrows()}
        sel_sup_label = col1.selectbox("Procurement Supplier", list(sup_dict.keys()))
        sel_sup_id = sup_dict[sel_sup_label]

        prods_p = execute_query("SELECT PRODUCT_ID, PRODUCT_NAME, UNIT_COST FROM PRODUCTS ORDER BY PRODUCT_NAME")
        prod_p_dict = {f"{r['PRODUCT_NAME']} (Cost: ₹{r['UNIT_COST']:,.2f})": (r['PRODUCT_ID'], r['UNIT_COST']) for _, r in prods_p.iterrows()}
        sel_prod_label = col2.selectbox("Product to Procure", list(prod_p_dict.keys()))
        p_id_purch, def_cost = prod_p_dict[sel_prod_label]

        c3, c4 = st.columns(2)
        purch_qty = c3.number_input("Restock Quantity", min_value=1, max_value=5000, value=25, step=1)
        purch_unit_cost = c4.number_input("Negotiated Unit Cost (₹)", min_value=1.0, value=float(def_cost), step=50.0)

        total_po_val = purch_qty * purch_unit_cost
        st.info(f"**Total Purchase Order Amount:** ₹{total_po_val:,.2f}")

        submit_po = st.form_submit_button("📥 Receive & Update Stock in Oracle", type="primary")

        if submit_po:
            try:
                with get_db_connection() as conn:
                    with conn.cursor() as cur:
                        item_obj_type = conn.gettype("T_ITEM_RECORD")
                        item_list_type = conn.gettype("T_ITEM_LIST")

                        item_rec = item_obj_type.newobject()
                        item_rec.PRODUCT_ID = p_id_purch
                        item_rec.QUANTITY = purch_qty
                        item_rec.UNIT_RATE = purch_unit_cost

                        items_collection = item_list_type.newobject([item_rec])

                        out_po_id = cur.var(oracledb.NUMBER)
                        out_po_total = cur.var(oracledb.NUMBER)

                        cur.callproc("RECORD_PURCHASE", [
                            sel_sup_id,
                            items_collection,
                            out_po_id,
                            out_po_total
                        ])

                        created_po = int(out_po_id.getvalue())
                        billed_po = float(out_po_total.getvalue())

                st.success(f"✅ Purchase Order **PO #{created_po}** completed! Total: ₹{billed_po:,.2f}. Inventory automatically incremented in Oracle.")
            except Exception as e:
                st.error(f"Oracle Error: {e}")

# ==============================================================================
# PAGE 5: LOW-STOCK RESTOCK ALERTS
# ==============================================================================
elif page == "⚠️ Low-Stock Restock Alerts":
    st.markdown('<p class="main-header">Reorder Threshold Alerts & Deficits</p>', unsafe_allow_html=True)
    st.markdown('<p class="sub-header">Products flagged automatically by Oracle view <code>VW_LOW_STOCK_PRODUCTS</code></p>', unsafe_allow_html=True)

    df_low = execute_query("""
        SELECT 
            PRODUCT_ID,
            PRODUCT_NAME,
            CATEGORY_NAME,
            QUANTITY_AVAILABLE,
            REORDER_LEVEL,
            DEFICIT_UNITS,
            RECOMMENDED_PURCHASE_QTY,
            ESTIMATED_PO_COST,
            ALERT_LEVEL
        FROM VW_LOW_STOCK_PRODUCTS
        ORDER BY QUANTITY_AVAILABLE ASC
    """)

    if df_low.empty:
        st.success("🎉 All inventory products are healthy and above their reorder thresholds!")
    else:
        st.warning(f"⚠️ **{len(df_low)} products require immediate replenishment!**")
        st.dataframe(
            df_low.style.format({
                "ESTIMATED_PO_COST": "₹{:,.2f}",
                "QUANTITY_AVAILABLE": "{:,}",
                "REORDER_LEVEL": "{:,}",
                "DEFICIT_UNITS": "{:,}",
                "RECOMMENDED_PURCHASE_QTY": "{:,}"
            }),
            use_container_width=True,
            hide_index=True
        )

# ==============================================================================
# PAGE 6: STOCK MOVEMENTS AUDIT
# ==============================================================================
elif page == "📜 Stock Movements Audit":
    st.markdown('<p class="main-header">Immutable Stock Movements Audit Trail</p>', unsafe_allow_html=True)
    st.markdown('<p class="sub-header">Chronological ledger from table <code>STOCK_MOVEMENTS</code> tracking all additions, deductions, and sales</p>', unsafe_allow_html=True)

    df_moves = execute_query("""
        SELECT 
            MOVEMENT_ID,
            MOVEMENT_DATE,
            PRODUCT_NAME,
            MOVEMENT_TYPE,
            QUANTITY,
            REFERENCE_ID,
            DESCRIPTION
        FROM VW_STOCK_MOVEMENTS
        ORDER BY MOVEMENT_ID DESC
        FETCH FIRST 50 ROWS ONLY
    """)

    st.dataframe(df_moves, use_container_width=True, hide_index=True)
