from flask import Flask, render_template, request, redirect, url_for, flash, jsonify
import oracledb
from datetime import datetime

app = Flask(__name__)
app.secret_key = "smartstock_oracle_super_secret_key"

DB_CONFIG = {
    "user": "smartstock_admin",
    "password": "SmartStock2026#",
    "host": "localhost",
    "port": 1521,
    "service_name": "FREEPDB1"
}

def get_db():
    return oracledb.connect(
        user=DB_CONFIG["user"],
        password=DB_CONFIG["password"],
        host=DB_CONFIG["host"],
        port=DB_CONFIG["port"],
        service_name=DB_CONFIG["service_name"]
    )

@app.route("/")
def dashboard():
    conn = get_db()
    cur = conn.cursor()
    try:
        cur.execute("SELECT COUNT(*) FROM PRODUCTS")
        total_prods = cur.fetchone()[0]

        cur.execute("SELECT PKG_SMARTSTOCK.GET_TOTAL_STOCK_VALUE('RETAIL') FROM DUAL")
        total_val = cur.fetchone()[0] or 0

        cur.execute("SELECT COUNT(*) FROM VW_LOW_STOCK_PRODUCTS")
        low_stock_count = cur.fetchone()[0]

        cur.execute("SELECT COUNT(*), NVL(SUM(TOTAL_AMOUNT), 0) FROM SALES")
        s_row = cur.fetchone()
        sales_count, sales_total = s_row[0], s_row[1]

        cur.execute("SELECT CATEGORY_NAME, TOTAL_UNITS_SOLD, GROSS_CATEGORY_REVENUE, PROFIT_MARGIN_PCT FROM VW_CATEGORY_PERFORMANCE ORDER BY GROSS_CATEGORY_REVENUE DESC")
        categories = cur.fetchall()

        cur.execute("""
            SELECT s.SALE_ID, s.CUSTOMER_NAME, s.SALE_DATE, s.TOTAL_AMOUNT, s.PAYMENT_METHOD, s.SALE_STATUS
            FROM SALES s
            ORDER BY s.SALE_ID DESC
            FETCH FIRST 8 ROWS ONLY
        """)
        recent_sales = cur.fetchall()

        return render_template("dashboard.html",
                               total_prods=total_prods,
                               total_val=total_val,
                               low_stock_count=low_stock_count,
                               sales_count=sales_count,
                               sales_total=sales_total,
                               categories=categories,
                               recent_sales=recent_sales)
    finally:
        cur.close()
        conn.close()

@app.route("/inventory")
def inventory():
    conn = get_db()
    cur = conn.cursor()
    try:
        cur.execute("""
            SELECT 
                PRODUCT_ID, PRODUCT_NAME, CATEGORY_NAME, 
                QUANTITY_AVAILABLE, REORDER_LEVEL, UNIT_PRICE, UNIT_COST, 
                INVENTORY_HEALTH_STATUS, LAST_UPDATED
            FROM VW_PRODUCT_INVENTORY
            ORDER BY PRODUCT_ID ASC
        """)
        products = cur.fetchall()

        cur.execute("SELECT CATEGORY_ID, CATEGORY_NAME FROM CATEGORIES ORDER BY CATEGORY_NAME")
        categories = cur.fetchall()

        return render_template("inventory.html", products=products, categories=categories)
    finally:
        cur.close()
        conn.close()

@app.route("/update-stock", methods=["POST"])
def update_stock():
    product_id = int(request.form["product_id"])
    new_qty = int(request.form["new_quantity"])
    reason = request.form.get("reason", "Web portal physical inventory count")
    
    conn = get_db()
    cur = conn.cursor()
    try:
        cur.callproc("UPDATE_STOCK", [product_id, new_qty, reason])
        flash(f"✅ Stock successfully updated to {new_qty} units in Oracle Database for Product #{product_id}!", "success")
    except Exception as e:
        flash(f"❌ Oracle Error: {str(e)}", "danger")
    finally:
        cur.close()
        conn.close()
    return redirect(url_for("inventory"))

@app.route("/update-price", methods=["POST"])
def update_price():
    product_id = int(request.form["product_id"])
    new_price = float(request.form["new_price"])
    new_cost = float(request.form["new_cost"])
    
    conn = get_db()
    cur = conn.cursor()
    try:
        cur.callproc("PKG_SMARTSTOCK.UPDATE_PRODUCT_PRICING", [product_id, new_price, new_cost])
        flash(f"✅ Pricing successfully updated in Oracle for Product #{product_id}! (Price: ₹{new_price:,.2f}, Cost: ₹{new_cost:,.2f})", "success")
    except Exception as e:
        flash(f"❌ Oracle Error: {str(e)}", "danger")
    finally:
        cur.close()
        conn.close()
    return redirect(url_for("inventory"))

@app.route("/add-product", methods=["POST"])
def add_product():
    name = request.form["product_name"]
    category_id = int(request.form["category_id"])
    price = float(request.form["unit_price"])
    cost = float(request.form["unit_cost"])
    reorder = int(request.form["reorder_level"])
    initial_stock = int(request.form["initial_stock"])

    conn = get_db()
    cur = conn.cursor()
    try:
        new_id_var = cur.var(oracledb.NUMBER)
        cur.callproc("ADD_PRODUCT", [name, category_id, price, cost, reorder, initial_stock, new_id_var])
        new_id = int(new_id_var.getvalue())
        flash(f"🎉 Product '{name}' onboarded in Oracle! Allocated Product ID: #{new_id} with {initial_stock} initial stock units.", "success")
    except Exception as e:
        flash(f"❌ Oracle Error: {str(e)}", "danger")
    finally:
        cur.close()
        conn.close()
    return redirect(url_for("inventory"))

@app.route("/sales", methods=["GET", "POST"])
def sales():
    conn = get_db()
    cur = conn.cursor()
    try:
        if request.method == "POST":
            customer = request.form["customer_name"]
            payment = request.form["payment_method"]
            product_id = int(request.form["product_id"])
            quantity = int(request.form["quantity"])

            cur.execute("SELECT UNIT_PRICE FROM PRODUCTS WHERE PRODUCT_ID = :1", [product_id])
            unit_price = cur.fetchone()[0]

            item_obj_type = conn.gettype("T_ITEM_RECORD")
            item_list_type = conn.gettype("T_ITEM_LIST")

            item_rec = item_obj_type.newobject()
            item_rec.PRODUCT_ID = product_id
            item_rec.QUANTITY = quantity
            item_rec.UNIT_RATE = unit_price

            items_coll = item_list_type.newobject([item_rec])

            out_sale_id = cur.var(oracledb.NUMBER)
            out_total = cur.var(oracledb.NUMBER)

            try:
                cur.callproc("RECORD_SALE", [customer, payment, items_coll, out_sale_id, out_total])
                created_id = int(out_sale_id.getvalue())
                billed_total = float(out_total.getvalue())
                flash(f"🎉 Sales Order SO #{created_id} created in Oracle! Billed: ₹{billed_total:,.2f}. Stock atomically deducted from INVENTORY.", "success")
            except Exception as e:
                flash(f"❌ Transaction Failed / Rejected by Oracle: {str(e)}", "danger")

            return redirect(url_for("sales"))

        # GET: Display all sales transactions
        cur.execute("""
            SELECT s.SALE_ID, s.SALE_DATE, s.CUSTOMER_NAME, s.PAYMENT_METHOD, 
                   COUNT(si.SALES_ITEM_ID) AS ITEMS_COUNT, s.TOTAL_AMOUNT, s.SALE_STATUS
            FROM SALES s
            JOIN SALES_ITEMS si ON s.SALE_ID = si.SALE_ID
            GROUP BY s.SALE_ID, s.SALE_DATE, s.CUSTOMER_NAME, s.PAYMENT_METHOD, s.TOTAL_AMOUNT, s.SALE_STATUS
            ORDER BY s.SALE_ID DESC
            FETCH FIRST 50 ROWS ONLY
        """)
        sales_list = cur.fetchall()

        cur.execute("SELECT PRODUCT_ID, PRODUCT_NAME, QUANTITY_AVAILABLE, UNIT_PRICE FROM VW_PRODUCT_INVENTORY WHERE QUANTITY_AVAILABLE > 0 ORDER BY PRODUCT_NAME")
        available_products = cur.fetchall()

        return render_template("sales.html", sales_list=sales_list, available_products=available_products)
    finally:
        cur.close()
        conn.close()

@app.route("/purchases", methods=["GET", "POST"])
def purchases():
    conn = get_db()
    cur = conn.cursor()
    try:
        if request.method == "POST":
            supplier_id = int(request.form["supplier_id"])
            product_id = int(request.form["product_id"])
            quantity = int(request.form["quantity"])
            unit_cost = float(request.form["unit_cost"])

            item_obj_type = conn.gettype("T_ITEM_RECORD")
            item_list_type = conn.gettype("T_ITEM_LIST")

            item_rec = item_obj_type.newobject()
            item_rec.PRODUCT_ID = product_id
            item_rec.QUANTITY = quantity
            item_rec.UNIT_RATE = unit_cost

            items_coll = item_list_type.newobject([item_rec])

            out_po_id = cur.var(oracledb.NUMBER)
            out_total = cur.var(oracledb.NUMBER)

            try:
                cur.callproc("RECORD_PURCHASE", [supplier_id, items_coll, out_po_id, out_total])
                po_id = int(out_po_id.getvalue())
                billed_po = float(out_total.getvalue())
                flash(f"🎉 Purchase Order PO #{po_id} created in Oracle! Billed: ₹{billed_po:,.2f}. Inventory stock incremented.", "success")
            except Exception as e:
                flash(f"❌ Oracle Error: {str(e)}", "danger")

            return redirect(url_for("purchases"))

        cur.execute("""
            SELECT pr.PURCHASE_ID, pr.PURCHASE_DATE, sup.SUPPLIER_NAME, sup.CITY,
                   COUNT(pi.PURCHASE_ITEM_ID) AS ITEMS_COUNT, pr.TOTAL_AMOUNT, pr.PURCHASE_STATUS
            FROM PURCHASES pr
            JOIN SUPPLIERS sup ON pr.SUPPLIER_ID = sup.SUPPLIER_ID
            JOIN PURCHASE_ITEMS pi ON pr.PURCHASE_ID = pi.PURCHASE_ID
            GROUP BY pr.PURCHASE_ID, pr.PURCHASE_DATE, sup.SUPPLIER_NAME, sup.CITY, pr.TOTAL_AMOUNT, pr.PURCHASE_STATUS
            ORDER BY pr.PURCHASE_ID DESC
            FETCH FIRST 50 ROWS ONLY
        """)
        purchases_list = cur.fetchall()

        cur.execute("SELECT SUPPLIER_ID, SUPPLIER_NAME, CITY FROM SUPPLIERS ORDER BY SUPPLIER_NAME")
        suppliers = cur.fetchall()

        cur.execute("SELECT PRODUCT_ID, PRODUCT_NAME, UNIT_COST FROM PRODUCTS ORDER BY PRODUCT_NAME")
        products = cur.fetchall()

        return render_template("purchases.html", purchases_list=purchases_list, suppliers=suppliers, products=products)
    finally:
        cur.close()
        conn.close()

@app.route("/low-stock")
def low_stock():
    conn = get_db()
    cur = conn.cursor()
    try:
        cur.execute("""
            SELECT 
                PRODUCT_ID, PRODUCT_NAME, CATEGORY_NAME, 
                QUANTITY_AVAILABLE, REORDER_LEVEL, DEFICIT_UNITS, 
                RECOMMENDED_PURCHASE_QTY, ESTIMATED_PO_COST, ALERT_LEVEL
            FROM VW_LOW_STOCK_PRODUCTS
            ORDER BY QUANTITY_AVAILABLE ASC
        """)
        alerts = cur.fetchall()
        return render_template("low_stock.html", alerts=alerts)
    finally:
        cur.close()
        conn.close()

@app.route("/audit")
def audit():
    conn = get_db()
    cur = conn.cursor()
    try:
        cur.execute("""
            SELECT 
                MOVEMENT_ID, MOVEMENT_DATE, PRODUCT_NAME, 
                CATEGORY_NAME, MOVEMENT_TYPE, QUANTITY, REFERENCE_ID, DESCRIPTION
            FROM VW_STOCK_MOVEMENTS
            ORDER BY MOVEMENT_ID DESC
            FETCH FIRST 100 ROWS ONLY
        """)
        movements = cur.fetchall()
        return render_template("audit.html", movements=movements)
    finally:
        cur.close()
        conn.close()

@app.route("/live-monitor")
def live_monitor():
    return render_template("live_monitor.html")

@app.route("/api/live-stream")
def api_live_stream():
    conn = get_db()
    cur = conn.cursor()
    try:
        cur.execute("""
            SELECT s.SALE_ID, s.CUSTOMER_NAME, TO_CHAR(s.SALE_DATE, 'YYYY-MM-DD HH24:MI:SS'), 
                   s.TOTAL_AMOUNT, s.SALE_STATUS
            FROM SALES s
            ORDER BY s.SALE_ID DESC
            FETCH FIRST 10 ROWS ONLY
        """)
        sales_rows = cur.fetchall()
        sales_data = [{
            "sale_id": r[0],
            "customer_name": r[1],
            "sale_date": r[2],
            "total_amount": float(r[3]),
            "sale_status": r[4]
        } for r in sales_rows]

        cur.execute("""
            SELECT p.PRODUCT_NAME, i.QUANTITY_AVAILABLE, p.REORDER_LEVEL, p.UNIT_PRICE
            FROM INVENTORY i
            JOIN PRODUCTS p ON i.PRODUCT_ID = p.PRODUCT_ID
            ORDER BY i.LAST_UPDATED DESC, i.QUANTITY_AVAILABLE ASC
            FETCH FIRST 12 ROWS ONLY
        """)
        inv_rows = cur.fetchall()
        inv_data = [{
            "product_name": r[0],
            "stock": r[1],
            "reorder": r[2],
            "unit_price": float(r[3])
        } for r in inv_rows]

        cur.execute("""
            SELECT sm.MOVEMENT_ID, TO_CHAR(sm.MOVEMENT_DATE, 'YYYY-MM-DD HH24:MI:SS'),
                   p.PRODUCT_NAME, sm.MOVEMENT_TYPE, sm.QUANTITY, sm.DESCRIPTION
            FROM STOCK_MOVEMENTS sm
            JOIN PRODUCTS p ON sm.PRODUCT_ID = p.PRODUCT_ID
            ORDER BY sm.MOVEMENT_ID DESC
            FETCH FIRST 10 ROWS ONLY
        """)
        mov_rows = cur.fetchall()
        mov_data = [{
            "movement_id": r[0],
            "movement_date": r[1],
            "product_name": r[2],
            "type": r[3],
            "quantity": r[4],
            "description": r[5]
        } for r in mov_rows]

        return jsonify({
            "sales": sales_data,
            "inventory": inv_data,
            "movements": mov_data
        })
    finally:
        cur.close()
        conn.close()

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=False)
