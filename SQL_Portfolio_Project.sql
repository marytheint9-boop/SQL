#1. The current department of each employee

SELECT
    de.emp_no,
    de.dept_no,
    d.dept_name
FROM dept_emp AS de
JOIN departments AS d ON de.dept_no = d.dept_no
WHERE de.to_date = '9999-01-01';


#2. Top 5 Highest-Paid Employees by Department and Gender 
# Using window functions, CTEs, joins and aggregation


WITH max_salary_per_emp AS (
  SELECT emp_no, MAX(salary) AS salary
  FROM salaries
  GROUP BY emp_no
),
emp_dept AS (
  SELECT de.emp_no, de.dept_no
  FROM dept_emp de
),
ranked AS (
  SELECT
    ed.dept_no,
    e.gender,
    ed.emp_no,
    ms.salary,
    ROW_NUMBER() OVER (
      PARTITION BY ed.dept_no, e.gender
      ORDER BY ms.salary DESC, ed.emp_no
    ) AS rn
  FROM emp_dept ed
  JOIN max_salary_per_emp ms ON ed.emp_no = ms.emp_no
  JOIN employees e           ON ed.emp_no = e.emp_no
),
dept_gender_avg AS (
  SELECT
    r.dept_no,
    r.gender,
    AVG(r.salary) AS avg_salary
  FROM ranked r
  GROUP BY r.dept_no, r.gender
)
SELECT
  r.dept_no,
  r.gender,
  r.emp_no,
  r.salary,
  dga.avg_salary,
  r.salary - dga.avg_salary AS diff_from_avg
FROM ranked r
JOIN dept_gender_avg dga
  ON r.dept_no = dga.dept_no
 AND r.gender  = dga.gender
WHERE r.rn <= 5
ORDER BY r.dept_no, r.gender, r.salary DESC;


# 3. Departments with average salary above 70,000

SELECT 
    d.dept_no,
    d.dept_name,
    AVG(s.salary) AS avg_salary
FROM departments d
JOIN dept_emp de 
    ON d.dept_no = de.dept_no
JOIN salaries s 
    ON de.emp_no = s.emp_no
GROUP BY 
    d.dept_no, d.dept_name
HAVING 
    AVG(s.salary) > 70000
ORDER BY 
    avg_salary DESC;
    
#4. The most common job title for each department
# Using JOIN, GROUP BY, Window Function (RANK) 

WITH title_counts AS (
    SELECT 
        d.dept_no,
        d.dept_name,
        t.title,
        COUNT(*) AS title_count,
        RANK() OVER (
            PARTITION BY d.dept_no 
            ORDER BY COUNT(*) DESC
        ) AS rnk
    FROM departments d
    JOIN dept_emp de 
        ON d.dept_no = de.dept_no
    JOIN titles t
        ON de.emp_no = t.emp_no
    GROUP BY 
        d.dept_no, d.dept_name, t.title
)
SELECT 
    dept_no,
    dept_name,
    title AS most_common_title,
    title_count
FROM title_counts
WHERE rnk = 1
ORDER BY dept_no;

#5. Employees who have changed departments more than 1 time
# Using Subquery, COUNT, GROUP BY, HAVING

SELECT 
    e.emp_no,
    CONCAT(e.first_name, ' ', e.last_name) AS full_name,
    COUNT(*) AS department_count
FROM dept_emp de
JOIN employees e ON de.emp_no = e.emp_no
GROUP BY e.emp_no, full_name
HAVING COUNT(*) > 2
ORDER BY department_count DESC;

#6. Salary growth percentage for each employee
# Using Window Function, CTE

WITH salary_with_lag AS (
    SELECT
        emp_no,
        salary,
        from_date,
        to_date,
        LAG(salary) OVER (
            PARTITION BY emp_no 
            ORDER BY from_date
        ) AS prev_salary
    FROM salaries
)
SELECT
    emp_no,
    salary,
    prev_salary,
    ROUND(
        CASE 
            WHEN prev_salary IS NULL THEN NULL
            ELSE ((salary - prev_salary) / prev_salary) * 100
        END, 2
    ) AS salary_growth_pct
FROM salary_with_lag
ORDER BY emp_no, from_date;

#7. Departments with the most gender diversity 
#Using CASE, Aggregation, GROUP BY

SELECT
    d.dept_no,
    d.dept_name,
    SUM(CASE WHEN e.gender = 'M' THEN 1 ELSE 0 END) AS male_count,
    SUM(CASE WHEN e.gender = 'F' THEN 1 ELSE 0 END) AS female_count,
    ABS(
        SUM(CASE WHEN e.gender = 'M' THEN 1 ELSE 0 END) - 
        SUM(CASE WHEN e.gender = 'F' THEN 1 ELSE 0 END)
    ) AS gender_diff
FROM departments d
JOIN dept_emp de ON d.dept_no = de.dept_no
JOIN employees e ON de.emp_no = e.emp_no
GROUP BY d.dept_no, d.dept_name
ORDER BY gender_diff ASC, d.dept_no;


#8. Each department manager’s average managed salary

SELECT
    d.dept_no,
    d.dept_name,
    m.emp_no AS manager_emp_no,
    CONCAT(e.first_name, ' ', e.last_name) AS manager_name,
    ROUND(AVG(s.salary), 2) AS avg_managed_salary
FROM departments d
JOIN dept_manager m 
    ON d.dept_no = m.dept_no
JOIN employees e 
    ON m.emp_no = e.emp_no
JOIN dept_emp de 
    ON d.dept_no = de.dept_no
JOIN salaries s 
    ON de.emp_no = s.emp_no
GROUP BY d.dept_no, d.dept_name, m.emp_no, manager_name
ORDER BY d.dept_no;

#9. A view of current employees with salary info and department-level summary

DELIMITER $$

CREATE PROCEDURE dept_salary_summary1(IN dept_param VARCHAR(10))
BEGIN
    SELECT 
        dept_no,
        COUNT(*) AS num_employees,
        AVG(salary) AS avg_salary,
        MIN(salary) AS min_salary,
        MAX(salary) AS max_salary
    FROM current_employee_salary
    WHERE dept_no = dept_param
    GROUP BY dept_no;
END $$

DELIMITER ;

DROP PROCEDURE dept_salary_summary1;

CALL dept_salary_summary1('d001');
