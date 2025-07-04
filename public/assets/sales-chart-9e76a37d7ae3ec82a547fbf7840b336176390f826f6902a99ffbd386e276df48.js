const formatCurrency = (num) => `₱${num.toLocaleString()}`;

let salesChart, totalSalesChart;
let monthlyTargetSales = {};

async function fetchTarget() {
    try {
        const response = await fetch("/api/life/agent_targets");
        if (!response.ok) throw new Error("Failed to fetch target data");

        const data = await response.json();
        const targetPremium = data.target_premium;
        const monthlyTarget = targetPremium / 12;

        monthlyTargetSales = {
            "January": monthlyTarget, "February": monthlyTarget, "March": monthlyTarget, "April": monthlyTarget,
            "May": monthlyTarget, "June": monthlyTarget, "July": monthlyTarget, "August": monthlyTarget,
            "September": monthlyTarget, "October": monthlyTarget, "November": monthlyTarget, "December": monthlyTarget
        };

        fetchSalesData(new Date().getFullYear());
    } catch (error) {
        console.error("Error fetching target data:", error);
    }
}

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

function initializeCharts(salesData, selectedMonth) {
    const allMonths = Object.keys(salesData);
    const currentMonthIndex = new Date().getMonth();
    const months = allMonths.slice(0, currentMonthIndex + 1);

    const salesChartElement = document.getElementById('salesChart');
    const totalSalesChartElement = document.getElementById('totalSalesChart');

    if (!salesChartElement || !totalSalesChartElement) return;

    if (salesChart) salesChart.destroy();
    if (totalSalesChart) totalSalesChart.destroy();

    // Monthly bar chart (non-cumulative)
    const ctx = salesChartElement.getContext('2d');
    salesChart = new Chart(ctx, {
        type: 'bar',
        data: {
            labels: ["Actual", "Target"],
            datasets: [{
                label: `${selectedMonth} Sales: ${formatCurrency(salesData[selectedMonth].actual)} | Target: ${formatCurrency(salesData[selectedMonth].target)}`,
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

    // Cumulative line chart
    const totalSalesCtx = totalSalesChartElement.getContext('2d');

    let totalActual = 0, totalTarget = 0;
    const cumulativeActual = months.map(month => {
        totalActual += salesData[month].actual;
        return totalActual;
    });

    const cumulativeTarget = months.map(month => {
        totalTarget += salesData[month].target;
        return totalTarget;
    });

    totalSalesChart = new Chart(totalSalesCtx, {
        type: 'line',
        data: {
            labels: months,
            datasets: [
                {
                    label: "Total Actual Sales",
                    data: cumulativeActual,
                    borderColor: "#28a745",
                    backgroundColor: "rgba(40, 167, 69, 0.2)",
                    fill: true,
                    tension: 0.3
                },
                {
                    label: "Total Target Sales",
                    data: cumulativeTarget,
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

// Update bar chart (non-cumulative)
function updateSalesChart(salesData, selectedMonth) {
    if (!salesChart) return;

    const actual = salesData[selectedMonth].actual;
    const target = salesData[selectedMonth].target;

    salesChart.data.datasets[0].label = `${selectedMonth} Sales: ${formatCurrency(actual)} | Target: ${formatCurrency(target)}`;
    salesChart.data.datasets[0].data = [actual, target];
    salesChart.update();
}

document.addEventListener("turbo:load", function () {
    fetchTarget();
});

document.addEventListener("turbo:render", function () {
    fetchTarget();
});
