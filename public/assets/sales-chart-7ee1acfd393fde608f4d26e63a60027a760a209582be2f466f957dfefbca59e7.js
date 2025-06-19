// Function to format numbers with commas
const formatCurrency = (num) => `₱${num.toLocaleString()}`;

let salesChart, totalSalesChart;
let monthlyTargetSales = {}; // Monthly targets
let cumulativeTargetSales = {}; // Cumulative targets

// Fetch target premium and set monthly target sales
async function fetchTarget() {
    try {
        const response = await fetch("/api/life/agent_targets");
        if (!response.ok) throw new Error("Failed to fetch target data");

        const data = await response.json();
        const targetPremium = data.target_premium;

        const monthlyTarget = targetPremium / 12;

        // Initialize monthly target sales
        const months = [
            "January", "February", "March", "April", "May", "June",
            "July", "August", "September", "October", "November", "December"
        ];

        let cumulative = 0;
        months.forEach((month, index) => {
            monthlyTargetSales[month] = monthlyTarget;
            cumulative += monthlyTarget;
            cumulativeTargetSales[month] = cumulative;
        });

        fetchSalesData(new Date().getFullYear());

    } catch (error) {
        console.error("Error fetching target data:", error);
    }
}

// Fetch and initialize sales data
async function fetchSalesData(year) {
    try {
        const response = await fetch(`/api/life/agent_sales/monthly_sales?year=${year}`);
        if (!response.ok) throw new Error("Failed to fetch sales data");

        const data = await response.json();
        const salesData = initializeSalesData(data);

        const monthSelector = document.getElementById('monthSelector');
        if (monthSelector) {
            monthSelector.innerHTML = '';

            Object.keys(monthlyTargetSales).forEach(month => {
                const option = document.createElement('option');
                option.value = month;
                option.textContent = month;
                monthSelector.appendChild(option);
            });

            monthSelector.value = "January";
            initializeCharts(salesData, "January");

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
        salesData[month] = {
            actual: 0,
            monthly_target: monthlyTargetSales[month],
            cumulative_target: cumulativeTargetSales[month]
        };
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
    const currentMonthIndex = new Date().getMonth();
    const visibleMonths = allMonths.slice(0, currentMonthIndex + 1);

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
            labels: ["Actual", "Cumulative Target"],
            datasets: [{
                label: `${selectedMonth} Sales`,
                data: [
                    salesData[selectedMonth].actual,
                    salesData[selectedMonth].cumulative_target
                ],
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

    // Line chart for performance
    const totalSalesCtx = totalSalesChartElement.getContext('2d');
    const monthlyActual = visibleMonths.map(month => salesData[month].actual);
    const cumulativeTargets = visibleMonths.map(month => salesData[month].cumulative_target);

    totalSalesChart = new Chart(totalSalesCtx, {
        type: 'line',
        data: {
            labels: visibleMonths,
            datasets: [
                {
                    label: "Actual Sales",
                    data: monthlyActual,
                    borderColor: "#28a745",
                    backgroundColor: "rgba(40, 167, 69, 0.2)",
                    fill: true,
                    tension: 0.3
                },
                {
                    label: "Cumulative Target",
                    data: cumulativeTargets,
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
    if (salesChart) {
        salesChart.data.datasets[0].label = `${selectedMonth} Sales`;
        salesChart.data.datasets[0].data = [
            salesData[selectedMonth].actual,
            salesData[selectedMonth].cumulative_target
        ];
        salesChart.update();
    }
}

// Listen for year changes
document.addEventListener("DOMContentLoaded", function () {
    document.getElementById('yearSelector')?.addEventListener('change', function () {
        const selectedYear = this.value;
        fetchSalesData(selectedYear);
    });
});

// Turbo support
document.addEventListener("turbo:load", function () {
    fetchTarget();
});
document.addEventListener("turbo:render", function () {
    fetchTarget();
});
