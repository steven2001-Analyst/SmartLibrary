
-- BUSINESS QUESTIONS

---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
💰 REVENUE & FINANCIAL HEALTH
---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--Q1: How much total fine revenue has the library collected Ovarall? Return: total_collected_tzs, total_fines_paid, avg_payment_tzs

SELECT
	FORMAT (SUM (Fine_amount_tzs),'N0') AS Total_Fines,
	FORMAT (SUM (Amount_Paid_tzs),'N0') AS Total_Amount_collected,
	FORMAT (ROUND (AVG (Amount_Paid_tzs),2),'N0') AS Average_payment
FROM Fines
WHERE Status IN ('Imelipwa','Sehemu')


--Q2: How much money is still owed to the library by members? Return: total_outstanding_tzs, members_with_debt, avg_debt_per_member_tzs

SELECT
    COUNT(DISTINCT Member_id) AS Members_with_debt,
	SUM(Fine_amount_tzs - Amount_Paid_tzs) AS Total_outstanding_tzs,
    SUM(Fine_amount_tzs - Amount_Paid_tzs) * 1.0
        / COUNT(DISTINCT Member_id) AS avg_debt_per_member_tzs
FROM Fines
WHERE Status IN ('Haijalipwa', 'Sehemu');

--Q3: Which payment method generates the most revenue? Return: payment_method, transaction_count, total_collected_tzs, avg_transaction_tzs, pct_of_total_revenue

SELECT
	Payment_Method,
	COUNT (*) AS Transaction_count,	
	SUM (Amount_paid_tzs) AS Total_collected_tzs,
	SUM (Amount_paid_tzs) / COUNT (*) AS Avg_transaction_tzs,
	SUM (Amount_paid_tzs) * 100.0 /
		(
			SELECT SUM (Amount_paid_tzs)
			FROM Fines
			WHERE Status IN ('imelipwa', 'sehemu')
		) AS Pct_of_total_revenue
FROM Fines
WHERE Status IN ('Imelipwa','Sehemu')
GROUP BY Payment_method
ORDER BY Pct_of_total_revenue DESC;


--Q4: Which fine type brings in the most money? Return: fine_type, count, total_fined_tzs, total_collected_tzs, outstanding_tzs, collection_rate_pct 

SELECT
	Fine_type,
	COUNT (*) AS Fine_Counts,
	ROUND(SUM (Fine_Amount_tzs),2) AS Total_fines,
	ROUND(SUM (Amount_Paid_tzs),2) AS Total_collected,
	ROUND(SUM (Fine_Amount_tzs) - SUM (Amount_Paid_tzs),2) AS Outstanding_tzs,
	ROUND ((SUM (Amount_Paid_tzs)/SUM (Fine_Amount_tzs) * 100),3) AS Collection_rate
FROM Fines
WHERE Status IN ('Imelipwa','Sehemu')
GROUP BY Fine_type
ORDER BY Collection_rate DESC
;

--Q5: What is the monthly fine collection trend in 2025? Return: month, fines_issued, total_fined_tzs, total_collected_tzs, outstanding_tzs, collection_rate_pct

SELECT
	MONTH (Fine_date) AS Month,
	COUNT (*) AS Fines_Issued,
	SUM (Fine_amount_tzs) AS Total_fined_tzs,
	SUM (Amount_paid_tzs) AS Total_collected_tzs,
	ROUND (SUM (Fine_amount_tzs) - SUM (Amount_paid_tzs),3) AS Outstanding_tzs,
	ROUND ((SUM (Amount_paid_tzs)/SUM (Fine_amount_tzs) * 100),3) AS Collection_rate_pct
FROM Fines
WHERE Status IN ('Imelipwa','Sehemu')
GROUP BY MONTH(Fine_date)
ORDER BY MONTH(Fine_date) ASC
;


----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
👥 MEMBER ENGAGEMENT & BEHAVIOR
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--Q6: Which membership type is the most active? Return: membership_type, total_members, and active_borrowers.

SELECT
	M.Membership_type,
	COUNT (DISTINCT M.Member_id) AS Total_members,
	COUNT (DISTINCT IB.Member_id) AS Active_borrowers
FROM Members as M
LEFT JOIN Issued_books AS IB
	ON M.Member_id = IB.Member_id
GROUP BY M.Membership_type
ORDER BY Active_borrowers DESC;


--Q7: How many members have expired memberships but are still borrowing books? Return: member_id, full_name, membership_type, expiry_date, days_expired

SELECT
	M.Member_id,
	(CONCAT_WS (' ',M.First_name,M.Last_name)) AS Full_name,
	M.Membership_type,
	M.Expiry_date,
	DATEDIFF(DAY, M.Expiry_date, GETDATE()) AS Days_expired,
	M.Max_books_allowed
FROM Members AS M
JOIN Issued_books AS IB
	ON M.Member_id = IB.Member_id
WHERE m.expiry_date < GETDATE()
	AND ib.status = 'Imetolewa'
ORDER BY days_expired ASC;


--Q8: Who are the top 20 most active members? Return: member_id, full_name, membership_type, region, total_books_borrowed, total_returned, total_fines_owed_tzs

SELECT TOP 20
	M.Member_id,
	(CONCAT_WS (' ',M.First_name,M.Last_name)) AS Full_name,
	M.Membership_type,
	M.Region,
	COUNT (DISTINCT IB.Issue_id) AS Total_books_borrowed,
	COUNT (DISTINCT R.Return_id) AS Returned_Books
FROM Members M
LEFT JOIN Issued_books IB 
	ON M.Member_id = IB.Member_id
LEFT JOIN returned_books R 
	ON M.Member_id = R.Member_id
GROUP BY M.member_id, 
	M.first_name, 
	M.last_name, 
	M.membership_type, 
	M.region
	--M.total_fines_tzs
ORDER BY total_books_borrowed DESC;


--Q9: Which members have outstanding fines above 50,000 TZS? Return: member_id, full_name, phone, email, total_debt_tzs, unpaid_fines_count, membership_type

SELECT
	M.Member_id,
	(CONCAT_WS (' ',M.First_name,M.Last_name)) AS Full_name,
	M.Membership_type,
	M.Phone,
	M.Email,
	COUNT (DISTINCT F.Fine_id) AS Unpaid_Fines,
	SUM (F.Fine_amount_tzs) - SUM (F.Amount_paid_tzs) AS Total_debt_tzs
FROM Members AS M
LEFT JOIN Fines AS F
	ON F.Member_id = M.Member_id
WHERE F.status IN ('Haijalipwa', 'Sehemu')
GROUP BY 
	M.Member_id,
	M.First_name,
	M.Last_name,
	M.Membership_type,
	M.Phone,
	M.Email
HAVING SUM (F.Fine_amount_tzs) - SUM (F.Amount_paid_tzs) > 50000
ORDER BY Total_debt_tzs DESC;


--Q10: What is the member retention rate by registration year? Return: cohort_year, registered_that_year, still_active, expired, suspended, retention_rate_pct

SELECT
    YEAR (Registration_date) AS Cohort_year,
    COUNT (*) AS Registered_That_Year,
    COUNT (CASE WHEN Status = 'Active' THEN 1 END) AS Still_Active,
    COUNT (CASE WHEN Status = 'Expired' THEN 1 END) AS Expired,
    COUNT (CASE WHEN Status = 'Suspended' THEN 1 END) AS Suspended,
    COUNT (CASE WHEN Status = 'Active' THEN 1 END) * 100.0
        / NULLIF(COUNT(*), 0) AS Retention_Rate_Pct
FROM Members
GROUP BY YEAR (Registration_date)
ORDER BY Cohort_year;


----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
📚 BOOK INVENTORY & UTILIZATION
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--Q11: What percentage of our book collection is actually being used? Return: total_book_titles, total_copies, copies_on_shelf, copies_borrowed, utilization_rate_pct, total_inventory_value_tzs

SELECT 
    COUNT (*) AS Total_book_titles,
    SUM (total_copies) AS Total_copies,
    SUM (available_copies) AS Copies_on_shelf,
    SUM (total_copies) - SUM (available_copies) AS Copies_borrowed,
    ROUND (
        (SUM (total_copies) - SUM (available_copies)) * 100.0
        / NULLIF (SUM (total_copies), 0),
        1 ) AS Utilization_rate_pct,
    ROUND (SUM (price_tzs * total_copies), 2) AS Total_inventory_value_tzs
FROM books;

--Q12: Which books have NEVER been issued (dead inventory)? Return: book_id, title, author, category_name, total_copies, price_tzs, date_added, days_idle, branch_name

SELECT 
    B.book_id,
    B.title,
    B.author,
    C.category_name,
    B.total_copies,
    B.price_tzs,
    B.date_added,
    DATEDIFF (DAY, B.date_added, GETDATE()) AS days_idle,
    BR.branch_name
FROM Books B
LEFT JOIN Issued_books IB
    ON B.book_id = IB.book_id
LEFT JOIN Categories C
    ON B.category_id = C.category_id
LEFT JOIN Branches BR
    ON B.branch_id = BR.branch_id
WHERE IB.book_id IS NULL;


--Q13: What are the top 20 most popular books? Return: book_id, title, author, category_name, language, times_issued, total_copies, available_copies, issues_per_copy

SELECT TOP 20
    B.Book_id,
    B.Title,
    B.Author,
    C.Category_name,
    B.Language,
    B.Total_copies,
    B.Available_copies,
    COUNT(IB.Issue_id) AS Times_issued,
    COUNT(IB.Issue_id) * 1.0 
        / NULLIF(B.Total_copies, 0) AS Issues_per_copy
FROM Books B
LEFT JOIN Issued_books IB
    ON B.Book_id = IB.Book_id
LEFT JOIN Categories C
    ON B.Category_id = C.Category_id
GROUP BY 
    B.Book_id,
    B.Title,
    B.Author,
    C.Category_name,
    B.Language,
    B.Total_copies,
    B.Available_copies
ORDER BY Times_issued DESC;

--Q14: How many books are in each condition, and what is the replacement cost? Return: condition, book_count, total_copies, total_replacement_cost_tzs, avg_price_tzs, pct_of_collection

SELECT 
    [Condition],
    COUNT(*) AS book_count,
    SUM (total_copies) AS total_copies,
    SUM(price_tzs * total_copies) AS total_replacement_cost_tzs,
    AVG(price_tzs) AS avg_price_tzs,
    COUNT(*) * 100.0 
        / SUM(COUNT(*)) OVER() AS pct_of_collection
FROM books
GROUP BY [Condition]
ORDER BY book_count DESC;

--Q15: Which categories have the highest demand vs supply gap? Return: category_name, total_books, total_copies, available_copies, currently_borrowed, total_issues and  demand_pct

SELECT 
    c.category_name,
    c.total_books,
    SUM(b.total_copies) AS total_copies,
    SUM(b.available_copies) AS available_copies,
    SUM(b.total_copies) - SUM(b.available_copies) AS currently_borrowed,
    COUNT(IB.Issue_id) AS total_issues,
    ROUND(
        (SUM(b.total_copies) - SUM(b.available_copies)) * 100.0
        / NULLIF(SUM(b.total_copies), 0),
        1
    ) AS demand_pct
FROM categories c
JOIN books b 
    ON c.category_id = b.category_id

LEFT JOIN issued_books IB
    ON b.book_id = IB.book_id

GROUP BY 
    c.category_id,
    c.category_name,
    c.total_books

ORDER BY demand_pct DESC;


------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
🏢 BRANCH PERFORMANCE & OPERATIONS
------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--16. Which branch is performing the best? Return: branch_name, region, total_books, total_copies, total_issues, active_librarians, active_members_count

SELECT 
    Br.Branch_name,
    Br.Region,
    COUNT(DISTINCT B.Book_id) AS Total_Books,
    SUM(B.Total_Copies) AS Total_Copies,
    COUNT(DISTINCT IB.Issue_id) AS Total_Issues,
    COUNT(DISTINCT CASE
        WHEN L.Status = 'Active'
        THEN L.Librarian_id
    END) AS Active_Librarians,
    COUNT(DISTINCT IB.Member_id) AS Active_Members_Count
FROM Branches Br
LEFT JOIN Books B
    ON Br.Branch_id = B.Branch_id
LEFT JOIN Librarians L
    ON Br.Branch_id = L.Branch_id
LEFT JOIN Issued_Books IB
    ON B.Book_id = IB.Book_id
WHERE Br.Status = 'Active'
GROUP BY
    Br.Branch_id,
    Br.Branch_name,
    Br.Region
ORDER BY Total_Issues DESC;

--Q17: Which branches have the most overdue books? Return: branch_name, region, overdue_count, avg_days_overdue, potential_fine_tzs, overdue_rate_pct

SELECT
    BR.Branch_Name,
    BR.Region,
    COUNT(*) AS Overdue_Count,
    AVG(DATEDIFF(DAY, IB.Due_Date, GETDATE())) AS Avg_Days_Overdue,
    SUM(DATEDIFF(DAY, IB.Due_Date, GETDATE()) * 500) AS Potential_Fine_TZS,
    ROUND(
        COUNT(*) * 100.0 /
        COUNT(*) OVER (PARTITION BY BR.Branch_ID),
        2
    ) AS Overdue_Rate_Pct
FROM Branches BR
JOIN Books B
    ON BR.Branch_ID = B.Branch_ID
JOIN Issued_Books IB
    ON B.Book_ID = IB.Book_ID
WHERE
    IB.Due_Date < GETDATE()
    AND IB.Status IN ('Imetolewa', 'Imechelewa')
GROUP BY
    BR.Branch_ID,
    BR.Branch_Name,
    BR.Region
ORDER BY Overdue_Count DESC;

--Q18: How does each region compare in library activity?Return: region, branches_count, total_books, total_copies, members_in_region, total_issues, total_fines_tzs, issues_per_branch

SELECT
    BR.Region,
    COUNT(DISTINCT BR.Branch_ID) AS Branches_Count,
    COUNT(DISTINCT B.Book_ID) AS Total_Books,
    SUM(B.Total_Copies) AS Total_Copies,
    COUNT(DISTINCT M.Member_ID) AS Members_In_Region,
    COUNT(DISTINCT IB.Issue_ID) AS Total_Issues,
    SUM (F.Fine_Amount_TZS) AS Total_Fines_TZS,
    ROUND(
        COUNT(DISTINCT IB.Issue_ID) * 1.0 /
        COUNT(DISTINCT BR.Branch_ID),
        1
    ) AS Issues_Per_Branch
FROM Branches BR
LEFT JOIN Books B
    ON BR.Branch_ID = B.Branch_ID
LEFT JOIN Issued_Books IB
    ON B.Book_ID = IB.Book_ID
LEFT JOIN Members M
    ON M.Region = BR.Region
LEFT JOIN Fines F
    ON IB.Issue_ID = F.Issue_ID
WHERE BR.Status = 'Active'
GROUP BY BR.Region
ORDER BY Total_Issues DESC;

--Q19: What is the librarian-to-books ratio per branch?Return: branch_name, region, total_book_copies, active_librarians, books_per_librarian, avg_librarian_salary_tzs
SELECT
    BR.Branch_Name,
    BR.Region,
    SUM(B.Total_Copies) AS Total_Book_Copies,

    COUNT(DISTINCT CASE
        WHEN L.Status = 'Active'
        THEN L.Librarian_ID
    END) AS Active_Librarians,

    ROUND(
        SUM(B.Total_Copies) * 1.0 /
        NULLIF(
            COUNT(DISTINCT CASE
                WHEN L.Status = 'Active'
                THEN L.Librarian_ID
            END), 0
        ),
        0
    ) AS Books_Per_Librarian,

    ROUND(
        AVG(CASE
            WHEN L.Status = 'Active'
            THEN L.Salary_TZS
        END),
        2
    ) AS Avg_Librarian_Salary_TZS

FROM Branches BR
LEFT JOIN Books B
    ON BR.Branch_ID = B.Branch_ID
LEFT JOIN Librarians L
    ON BR.Branch_ID = L.Branch_ID

WHERE BR.Status = 'Active'

GROUP BY
    BR.Branch_ID,
    BR.Branch_Name,
    BR.Region

ORDER BY Books_Per_Librarian DESC;

--Q20: Which librarians process the most transactions? Return: librarian_name, position, branch_name, books_issued, books_received, total_transactions, fines_collected_tzs, avg_transactions_per_day

SELECT TOP 20
    L.First_Name + ' ' + L.Last_Name AS Librarian_Name,
    L.Position,
    BR.Branch_Name,
    COUNT(DISTINCT IB.Issue_ID) AS Books_Issued,
    COUNT(DISTINCT RB.Return_ID) AS Books_Received,
    COUNT(DISTINCT IB.Issue_ID) +
    COUNT(DISTINCT RB.Return_ID) AS Total_Transactions,
    COALESCE(SUM(F.Amount_Paid_TZS), 0) AS Fines_Collected_TZS,
    ROUND(
        CAST(
            COUNT(DISTINCT IB.Issue_ID) +
            COUNT(DISTINCT RB.Return_ID)
            AS DECIMAL(10,2)
        )
        / NULLIF(DATEDIFF(DAY, L.Hire_Date, GETDATE()), 0),
        2
    ) AS Avg_Transactions_Per_Day

FROM Librarians L
JOIN Branches BR
    ON L.Branch_ID = BR.Branch_ID
LEFT JOIN Issued_Books IB
    ON L.Librarian_ID = IB.Librarian_ID
LEFT JOIN Returned_Books RB
    ON L.Librarian_ID = RB.Librarian_ID
LEFT JOIN Fines F
    ON L.Librarian_ID = F.Processed_By
WHERE L.Status = 'Active'
GROUP BY
    L.Librarian_ID,
    L.First_Name,
    L.Last_Name,
    L.Position,
    BR.Branch_Name,
    L.Hire_Date

ORDER BY Total_Transactions DESC;