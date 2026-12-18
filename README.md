# Airbnb Listing Segmentation & Pricing Analysis

An end-to-end analysis of **279,712 Airbnb listings and 5.37 million reviews across 10 cities**. The project standardizes prices to USD, builds a city-relative price measure, segments listings with K-Means clustering, and delivers the results in an interactive Power BI dashboard.

**Tools:** SQL Server, Python (Pandas, NumPy, scikit-learn, Matplotlib, Seaborn), Power BI

![Airbnb Listing Analysis Dashboard](screenshots/Dashboard.png)

---

## Business Questions

1. How do Airbnb prices differ across cities and property types, once prices are made comparable?
2. Do listings fall into distinct groups, and how should each group be treated differently?
3. Which cities are dominated by which kinds of listings?

---

## Key Findings

- **Prices differ sharply by city.** Median nightly price (USD, 2021 average rates): New York $98, Paris $95, Sydney $90, Rome $77, Cape Town $71, Rio de Janeiro $52, Hong Kong $49, Bangkok $34, Mexico City $32, Istanbul $28.
- **Room type matters.** Entire places have a median price of $90, hotel rooms $79, private rooms $45 and shared rooms $23.
- **Capacity drives price, quality scores barely do.** Price has a Spearman correlation of 0.44 with guest capacity and 0.42 with bedrooms, but only 0.05 with review rating and 0.02 with review count.
- **Multi-listing hosts price lower.** Listings from hosts with more than one listing (46% of the data) have a median price of $63.90, against $76.90 for single-listing hosts.
- **Six listing segments emerge** (profiled below). The largest is Established Mainstream (45.8% of listings); the smallest is Low-Rated (5.0%).
- **Cities have different "personalities."** About 60% of New York listings are Long-Stay (30-night minimum), 30% of Hong Kong listings belong to Professional Hosts, and 47% of Istanbul listings are New / Low-Review.

---

## Listing Segments

K-Means (K = 6) on 276,846 listings. Values are medians unless stated.

| Segment | Listings | Share | Median price (USD) | Price vs city median | Guests | Min. nights | Median rating | Median reviews | Host's listings | Business reading |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Established Mainstream | 126,851 | 45.8% | $65 | 0.91x | 2 | 2 | 97 | 12 | 1 | Typical well-reviewed short-stay listings; the market benchmark |
| New / Low-Review | 63,070 | 22.8% | $60 | 1.00x | 2 | 2 | n/a (unrated) | 0 | 1 | No reviews or ratings yet; newly listed or inactive |
| Long-Stay | 33,582 | 12.1% | $77 | 0.91x | 2 | 30 | 97 | 2 | 1 | Monthly-stay market; best compared on monthly, not nightly, price |
| Premium Large Properties | 21,857 | 7.9% | $259 | 3.79x | 7 | 3 | 98 | 2 | 2 | Big properties for groups; high revenue per booking |
| Professional Hosts | 17,632 | 6.4% | $80 | 1.21x | 3 | 2 | 94 | 1 | 66 | Hosts running many listings like a business |
| Low-Rated | 13,854 | 5.0% | $59 | 0.84x | 2 | 2 | 75 | 2 | 2 | Review scores about 20 points below other segments; quality risk |

Ratings use the original review scores (`review_scores_rating_raw`), not the median-filled values used for modeling, so unrated listings show as n/a.

The full table is in [`segment_profile.csv`](segment_profile.csv).

### How each segment could be used

- **Established Mainstream:** use as the pricing benchmark for new hosts in each city.
- **New / Low-Review:** support with onboarding and first-review incentives; compare their pricing carefully, since there is little guest feedback to justify a premium.
- **Long-Stay:** analyze monthly revenue instead of nightly rate, and treat separately in pricing tools.
- **Premium Large Properties:** price on capacity (per guest) and target group and family travel.
- **Professional Hosts:** relevant for account management and policy, since one host controls many listings.
- **Low-Rated:** flag for quality monitoring and host coaching.

---

## Data Flow

```text
Raw Listings + Reviews (CSV)
        |
        v
Notebook 01: raw data profiling (structure, duplicates, missing values)
        |
        v
SQL Server: import -> quality checks -> USD price normalization
        |
        v
Analytical view (vw_AirbnbAnalytics): cleaned listings, price_usd, city 99th-percentile flag
        |
        v
Notebook 02: feature engineering -> scaling -> K-Means -> segment profiling
        |
        v
final_airbnb_clusters.csv -> SQL final table -> dashboard views
        |
        v
Power BI dashboard
```

---

## Repository Structure

```text
Data/         final_airbnb_clusters.csv, segment_profile.csv
notebooks/    01_Airbnb_Data_Profiling.ipynb, 02_Airbnb_Clustering.ipynb
sql/          01_Data_Import.sql ... 08_Data_Quality_Log.sql
powerbi/      Dashboard.pbix
screenshots/  Dashboard.png
```

Raw `Listings.csv` and `Reviews.csv` are not included because of their size.

---

## Methodology

### Data quality
Checks covered duplicate listings, duplicate reviews, missing values, non-positive prices, listings with and without reviews, and orphan reviews. Review IDs are not globally unique, so uniqueness was validated with the composite key `(listing_id, review_id)`.

### Data funnel

| Stage | Listings | Removed | Reason |
|---|---:|---:|---|
| Raw listings imported | 279,712 | 0 | Original import |
| Valid price | 279,599 | 113 | Missing or non-positive price |
| Modeling population | 276,846 | 2,753 | Above the city's 99th-percentile price |

### Price normalization
Raw prices are in local currencies and cannot be compared across cities. Three price fields are kept:

| Field | Meaning |
|---|---|
| `price` | Original local-currency price (never overwritten) |
| `price_usd` | Price converted with 2021 annual average exchange rates, for cross-city reporting |
| `price_vs_city_median` | Listing price divided by its city's median price (1.00 = typical for that city) |

### Outliers
Listings above their **own city's 99th-percentile price** are treated as extreme-price listings and excluded from clustering, so very expensive listings do not dominate the segments. A per-city threshold is used because price levels differ greatly between cities.

### Features
Eight features were used: `price_vs_city_median`, `accommodates`, `bedrooms`, `minimum_nights_log`, `review_scores_rating`, `total_reviews_log`, `host_total_listings_count_log` and `rating_missing`. Skewed variables were transformed with `log1p`, missing values were median-imputed (with a missing-rating flag), and all features were standardized with `StandardScaler`.

### Choosing K and validating the result
Silhouette scores were compared for K = 2 to 10 (K-Means fitted on a 20,000-listing sample):

| K | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Silhouette | 0.2759 | 0.2831 | 0.2986 | 0.2999 | 0.2997 | 0.2768 | 0.2956 | 0.2466 | 0.2533 |

The scores are almost identical for K = 4, 5 and 6 (0.2986 to 0.2999), and the elbow plot shows no sharp bend, so the choice was made on interpretability. Comparing K = 5 with K = 6 shows what the sixth cluster adds: at K = 5, the five other segments are reproduced almost exactly (98.8% to 99.9% of each segment stays together), but the 17,632 Professional Hosts listings (median 66 listings per host) are scattered across all five clusters, with the largest shares going to Established Mainstream (41%) and Long-Stay (27%). K = 6 was therefore chosen because it isolates a business-relevant group that K = 5 would hide. The final model, fitted on all 276,846 listings, has a silhouette score of **0.3041** on a 20,000-listing sample, which indicates moderate separation: segments overlap, so they should be read as useful groupings, not hard categories.

Stability was tested by re-fitting K-Means with five different random seeds on 60,000-listing subsamples and comparing each result with the final segments using the Adjusted Rand Index (ARI). The scores were 0.936, 0.988, 0.928, 0.992 and 0.989 (average **0.967**), so the segments are highly stable. Listings are sorted by `listing_id` before clustering so results are reproducible.

---

## Dashboard

The Power BI dashboard is connected to the SQL dashboard views and supports city filtering and segment comparison across listing counts, median price, reviews, ratings, guest capacity and minimum stay.

---

## Limitations

- **Prices are asking prices, not revenue.** The data has no occupancy or booking information.
- **Exchange rates are 2021 annual averages,** an approximation, not the rate on each listing's date.
- **Segments are unsupervised.** They describe patterns in the data; they are not ground truth.
- **Moderate cluster separation** (silhouette about 0.31), so some listings sit near segment boundaries.
- **Extreme-price listings** (above each city's 99th percentile) were excluded from clustering.
- **City patterns are descriptive.** For example, the high share of Long-Stay listings in New York may reflect local short-term rental rules, but this project does not test that.

---

## How to Run

1. Load the raw data into SQL Server by running the scripts in `sql/` in numeric order from `01` to `05`.
2. Run notebook `01_Airbnb_Data_Profiling.ipynb` for raw-data profiling (it needs `Listings.csv` and `Reviews.csv` in the notebook folder; they are not included in this repository).
3. Run notebook `02_Airbnb_Clustering.ipynb`, which reads `vw_AirbnbAnalytics`, builds the segments and exports `final_airbnb_clusters.csv`.
4. Run `06_Final_Cluster_Table.sql` and `07_Dashboard_Views.sql`, then `08_Data_Quality_Log.sql`.
5. Open `powerbi/Dashboard.pbix` and refresh.
