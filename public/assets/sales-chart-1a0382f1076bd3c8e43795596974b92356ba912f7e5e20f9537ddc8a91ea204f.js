// Function to format numbers with commas
const formatCurrency = (num) => ₱${num.toLocaleString()};

let salesChart, totalSalesChart; // Declare chart variables globally
let monthlyTargetSales = {}; // This will store monthly targets

// Fetch target premium and set monthly target sales
async function fetchTarget() {
    try {
        const response = await fetch("/api/life/agent_targets"); // API endpoint
        if (!response.ok) throw new Error("Failed to fetch target data");

        const data = await response.json();
        const targetPremium = data.target_premium; // Extract target from API response

        // Calculate monthly target by dividing by 12
        const monthlyTarget = targetPremium / 12;
        
        // Populate monthlyTargetSales with the calculated value
        monthlyTargetSales = {
            "January": monthlyTarget, "February": monthlyTarget, "March": monthlyTarget, "April": monthlyTarget,
            "May": monthlyTarget, "June": monthlyTarget, "July": monthlyTarget, "August": monthlyTarget,
            "September": monthlyTarget, "October": monthlyTarget, "November": monthlyTarget, "December": monthlyTarget
        };

        // Fetch sales data after setting monthly targets
        fetchSalesData(new Date().getFullYear());

    } catch (error) {
        console.error("Error fetching target data:", error);
    }
}

// Fetch and initialize sales data
async function fetchSalesData(year) {
    try {
        const response = await fetch(/api/life/agent_sales/monthly_sales?year=${year});
        if (!response.ok) throw new Error("Failed to fetch sales data");

        const data = await response.json();
        const salesData = initializeSalesData(data);

        // Reset month selector to January when year changes
        const monthSelector = document.getElementById('monthSelector');
        if (monthSelector) {
            monthSelector.innerHTML = ''; // Clear old options

            Object.keys(monthlyTargetSales).forEach(month => {
                const option = document.createElement('option');
                option.value = month;
                option.textContent = month;
                monthSelector.appendChild(option);
            });

            monthSelector.value = "January"; // Set default month
            initializeCharts(salesData, "January"); // Reinitialize charts with default month

            monthSelector.addEventListener('change', function () {
                updateSalesChart(salesData, this.value);
            });
        }

    } catch (error) {
        console.error("Error fetching sales data:", error);
    }
}

// Initialize sales data with actual sales from API
function initializeSalesData(data) {
    const salesData = {};

    Object.keys(monthlyTargetSales).forEach(month => {
        salesData[month] = { actual: 0, target: monthlyTargetSales[month] };
    });

    data.forEach(({ month, total_sales }) => {
        if (salesData[month] !== undefined) {
            salesData[month].actual = total_sales;
        }
    });

    return salesData;
}

// Initialize and update charts
function initializeCharts(salesData, selectedMonth) {
    const allMonths = Object.keys(salesData);

    const currentMonthIndex = new Date().getMonth(); // 0 = January
    const visibleMonths = allMonths.slice(0, currentMonthIndex + 1); // up to current month

    const salesChartElement = document.getElementById('salesChart');
    const totalSalesChartElement = document.getElementById('totalSalesChart');

    if (!salesChartElement || !totalSalesChartElement) return;

    if (salesChart) salesChart.destroy();
    if (totalSalesChart) totalSalesChart.destroy();

    // Bar chart for selected month
    const ctx = salesChartElement.getContext('2d');
    salesChart = new Chart(ctx, {
        type: 'bar',
        data: {
            labels: ["Total Income", "Target Income"],
            datasets: [{
                label: ${selectedMonth} Sales (Actual: ${formatCurrency(salesData[selectedMonth].actual)}, Target: ${formatCurrency(salesData[selectedMonth].target)}),
                data: [salesData[selectedMonth].actual, salesData[selectedMonth].target],
                backgroundColor: ["#28a745", "#ffc107"],
                borderWidth: 1
            }]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            scales: { y: { beginAtZero: true } }
        }
    });

    // Line chart for monthly performance (up to current month)
    const totalSalesCtx = totalSalesChartElement.getContext('2d');
    const monthlyActual = visibleMonths.map(month => salesData[month].actual);

    // Calculate cumulative target for each month
    const monthlyTargetValue = monthlyTargetSales[visibleMonths[0]];
    const monthlyTarget = visibleMonths.map((_, index) => monthlyTargetValue * (index + 1));

    totalSalesChart = new Chart(totalSalesCtx, {
        type: 'line',
        data: {
            labels: visibleMonths,
            datasets: [
                {
                    label: "Monthly Actual Sales",
                    data: monthlyActual,
                    borderColor: "#28a745",
                    backgroundColor: "rgba(40, 167, 69, 0.2)",
                    fill: true,
                    tension: 0.3
                },
                {
                    label: "Cumulative Target Sales",
                    data: monthlyTarget,
                    borderColor: "#ffc107",
                    backgroundColor: "rgba(255, 193, 7, 0.2)",
                    fill: true,
                    tension: 0.3
                }
            ]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            scales: { y: { beginAtZero: true } }
        }
    });
}

// Function to update sales chart when month changes
function updateSalesChart(salesData, selectedMonth) {
    if (!salesChart) return;

    const months = Object.keys(salesData);
    const monthIndex = months.indexOf(selectedMonth);

    let cumulativeActual = 0;
    let cumulativeTarget = 0;

    for (let i = 0; i <= monthIndex; i++) {
        cumulativeActual += salesData[months[i]].actual;
        cumulativeTarget += salesData[months[i]].target;
    }

    salesChart.data.datasets[0].label = `Cumulative Sales up to ${selectedMonth} (Actual: ${formatCurrency(cumulativeActual)}, Target: ${formatCurrency(cumulativeTarget)})`;
    salesChart.data.datasets[0].data = [cumulativeActual, cumulativeTarget];
    salesChart.update();
}


// Listen for year selection changes and fetch new data
document.addEventListener("DOMContentLoaded", function () {
    document.getElementById('yearSelector')?.addEventListener('change', function () {
        const selectedYear = this.value;
        fetchSalesData(selectedYear);
    });
});

// Ensure the charts load correctly with Turbo
document.addEventListener("turbo:load", function () {
    fetchTarget();
});

document.addEventListener("turbo:render", function () {
    fetchTarget();
});
