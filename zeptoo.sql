CREATE DATABASE zepto;

USE zepto;

CREATE TABLE zepto (
	sku_id					SERIAL PRIMARY KEY,
    category				VARCHAR(120),
    name					VARCHAR(150),
    mrp						NUMERIC(8,2),
    discountpercent			NUMERIC(5,2),
    availablequantity 		INTEGER,
    discountedsellingprice 	NUMERIC(8,2),
    weightingms				INTEGER,
    outofstock				BOOLEAN,
    quantity				INTEGER
);

-- DATA INSPECTION
DESCRIBE zepto;
SELECT * FROM zepto LIMIT 100;

-- Hitung jumlah total baris data dalam tabel
SELECT COUNT(*) AS jumlah_data FROM zepto;

-- Menampilkan daftar kategori unik (tanpa duplikat)
SELECT DISTINCT category FROM zepto;
-- Menghitung jumlah kategori unik yang ada
SELECT COUNT(DISTINCT category) AS jumlah_kategori FROM zepto;

-- Menampilkan daftar produk unik (tanpa duplikat)
SELECT DISTINCT name FROM zepto;
-- Menghitung jumlah produk unik yang ada
SELECT COUNT(DISTINCT name) AS jumlah_produk FROM zepto;

-- Mengecek nilai maksimum, minimum, dan rata-rata dari MRP (harga normal sebelum diskon)
SELECT MAX(mrp), MIN(mrp), avg(mrp) FROM zepto;

-- Mengecek nilai maksimum, minimum, dan rata-rata dari persentase diskon
SELECT MAX(discountpercent), MIN(discountpercent), avg(discountpercent) FROM zepto;

-- Mengecek nilai maksimum, minimum, dan rata-rata dari stok produk yang tersedia
SELECT MAX(availablequantity), MIN(availablequantity), avg(availablequantity) FROM zepto;

-- Mengecek nilai maksimum, minimum, dan rata-rata dari harga jual setelah diskon
SELECT MAX(discountedsellingprice), MIN(discountedsellingprice), avg(discountedsellingprice) FROM zepto;

-- Mengecek nilai maksimum, minimum, dan rata-rata dari berat produk (dalam gram)
SELECT MAX(weightInGms), MIN(weightInGms), AVG(weightInGms) FROM zepto;

-- Mengecek jumlah produk berdasarkan status stok (habis atau tersedia)
SELECT
	outOfStock,
    COUNT(outOfStock) AS jmlh
FROM zepto
GROUP BY outOfStock;

-- Mengecek nilai maksimum, minimum, dan rata-rata dari kolom quantity
SELECT MAX(quantity), MIN(quantity), AVG(quantity) FROM zepto;

-- Mengecek data yang memiliki nilai kosong (NULL atau blank string) atau harga bernilai nol
-- Ditemukan 1 produk yang memiliki mrp dan discountedselling price = 0 (anomali)
SELECT * FROM zepto WHERE
	sku_id IS NULL OR sku_id = '' OR
	category IS NULL OR category = '' OR
	name IS NULL OR name = '' OR 
	mrp IS NULL OR mrp = 0 OR
	discountedsellingprice IS NULL OR discountedsellingprice = 0;

-- Mengecek kemungkinan adanya data duplikat berdasarkan kombinasi kolom tertentu
-- Beberapa produk ada yang masuk kedalam beberapa kategori sekaligus
WITH duplicate_value AS (
SELECT
	*,
    ROW_NUMBER () OVER (PARTITION BY name, mrp, discountedsellingprice, weightingms) AS dup
FROM zepto
)
SELECT * FROM duplicate_value
WHERE dup > 1
ORDER BY dup ASC;

-- Mengecek ketidaksesuaian data antara status out of stock dengan jumlah stok tersedia
SELECT * FROM zepto 
WHERE outofstock = TRUE AND availablequantity > 0;

-- Mengecek data yang memiliki harga jual diskon lebih tinggi dari harga normal (MRP)
SELECT * FROM zepto
WHERE discountedsellingprice > mrp;

-- Mengecek data yang memiliki nilai persentase diskon tidak wajar (kurang dari 0% atau lebih dari 100%)
SELECT * FROM zepto
WHERE discountpercent < 0 OR discountpercent > 100;

-- Mengecek produk yang muncul di lebih dari 1 kategori
-- Bebeberapa produk ada yang muncul di beberapa kategori sekaligus
SELECT name, COUNT(DISTINCT category) AS jumlah_kategori
FROM zepto
GROUP BY name
HAVING COUNT(DISTINCT category) > 1;

-- Mengecek data produk dengan berat tidak wajar (< 1 gram atau > 50 kg)
SELECT *
FROM zepto
WHERE weightInGms < 1 OR weightInGms > 50000;

-- DATA CLEANSING

-- Menghilangkan data yang memiliki mrp dan discounted selling price = 0
CREATE TABLE zepto_final1 AS
SELECT * FROM zepto
WHERE mrp != 0 AND discountedsellingprice != 0;

SELECT * FROM zepto_final1;

-- Konversi paise ke rupee
UPDATE zepto_final1
SET mrp = mrp / 100.0,
discountedsellingprice = discountedsellingprice/100.0;

SELECT * FROM zepto_final1;


-- Table versi 2 (1 produk 1 kategori)
CREATE TABLE zepto_final2 (
	sku_id					VARCHAR(50) PRIMARY KEY,
    category				VARCHAR(120),
    name					VARCHAR(150),
    mrp						NUMERIC(8,2),
    discountpercent			NUMERIC(5,2),
    availablequantity 		INTEGER,
    discountedsellingprice 	NUMERIC(8,2),
    weightingms				INTEGER,
    outofstock				TEXT,
    quantity				INTEGER
);

INSERT INTO zepto_final2 (sku_id, category, name, mrp, discountpercent, availablequantity, discountedsellingprice, weightingms, outofstock,quantity)
WITH rank_kategori AS(
SELECT
	*,
    ROW_NUMBER() OVER (PARTITION BY name ORDER BY category ASC) AS priority
FROM zepto_final1
)
SELECT 
sku_id, category, name, mrp, discountpercent, availablequantity, discountedsellingprice, weightingms, outofstock,quantity
FROM rank_kategori
WHERE priority = 1;

SELECT * FROM zepto_final2;

WITH chekDup AS (SELECT name, category, count(*) AS chekk FROM zepto_final2 GROUP BY name,category)
SELECT * FROM chekDup WHERE chekk > 1;

-- STUDY CASE

-- Find top 10 produk base on discount percentage
SELECT name, mrp, discountpercent FROM zepto_final2
ORDER BY discountpercent DESC LIMIT 10;

--  Product with high MRP but out of stock
SELECT
	name,
    mrp
FROM zepto_final2
WHERE outofstock = 'TRUE' AND mrp > 300
ORDER BY mrp DESC;

-- Mencari produk dengan mrp lebih dari 500 rupee dan diskon <10%
SELECT
	name,
    mrp,
    discountpercent
FROM zepto_final2
WHERE mrp > 500 AND discountpercent < 10
ORDER BY mrp DESC;

SELECT * FROM zepto_final2;
-- Mencari top 5 kategori dengan rata rata persentase diskon tertinggi
SELECT
	category,
    AVG(discountpercent) AS avg_pctg_dscnt
FROM zepto_final2
GROUP BY 1 ORDER BY 2 DESC LIMIT 5;

SELECT
	name,
    discountedsellingprice,
    weightingms,
    (discountedsellingprice / weightingms) AS price_per_grams
FROM zepto_final2
WHERE weightingms >= 100
ORDER BY 4 ASC;

-- Grouping product base on Weight in Gram
SELECT
	name,
    weightingms,
    CASE
		WHEN weightingms < 1000 THEN 'Low'
        WHEN weightingms < 5000 THEN 'Medium'
		ELSE 'Bulk'
	END AS weightCategory
FROM zepto_final2
ORDER BY weightingms ASC;

-- Total inventory weight
SELECT
	category,
    SUM(weightingms*availablequantity) AS weight_total
FROM zepto_final2
GROUP BY category ORDER BY 2 DESC;

-- Revenue Contribution / Category
SELECT
	category,
    SUM(discountedsellingprice * quantity) AS total_penjualan
FROM zepto_final2
GROUP BY category
ORDER BY 2 DESC;

--  Revenue Potential Gap
WITH gap AS (
    SELECT
        name,
        quantity,
        availablequantity,
        discountedsellingprice,
        (discountedsellingprice * quantity) AS realized_revenue,
        (discountedsellingprice * (quantity + availablequantity)) AS potential_revenue,
        ((discountedsellingprice * (quantity + availablequantity)) - (discountedsellingprice * quantity)) AS lost_revenue
    FROM zepto_final2
)
SELECT 
    name,
    quantity,
    availablequantity,
    discountedsellingprice,
    realized_revenue,
    potential_revenue,
    lost_revenue,
    (lost_revenue / potential_revenue) * 100 AS gap_percentage
FROM gap
ORDER BY lost_revenue DESC;

-- Apakah produk dengan high diskon >=30% memiliki kontribusi revenue tinggi juga ?
SELECT
	CASE
		WHEN discountpercent >= 30 THEN 'High Discount'
        ELSE 'Low Discount'
	END AS discountCategory,
    SUM(quantity * discountedsellingprice) AS total_penjualan
FROM zepto_final2 GROUP BY 1;




