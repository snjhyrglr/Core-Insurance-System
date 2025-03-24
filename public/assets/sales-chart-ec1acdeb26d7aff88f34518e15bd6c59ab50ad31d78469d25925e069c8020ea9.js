                                
// Function to format numbers with commas
const formatCurrency = (num) => `₱${num.toLocaleString()}`;

const manualTargetSales = {
  "January": 70000, "February": 80000, "March": 90000, "April": 100000,
  "May": 110000, "June": 120000, "July": 130000, "August": 140000,
  "September": 150000, "October": 160000, "November": 170000, "December": 180000
};

let salesChart, totalSalesChart; // Declare chart variables globally

// Fetch and initialize sales data
async function fetchSalesData(year) {
  try {
    const response = await fetch(`/api/life/agent_sales/monthly_sales?year=${year}`);
    if (!response.ok) throw new Error("Failed to fetch data");

    const data = await response.json();
    const salesData = initializeSalesData(data);

    // Reset month selector to January when year changes
    const monthSelector = document.getElementById('monthSelector');
    monthSelector.innerHTML = ''; // Clear old options

    Object.keys(manualTargetSales).forEach(month => {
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

  } catch (error) {
    console.error("Error fetching sales data:", error);
  }
}

// Initialize sales data with actual sales from API
function initializeSalesData(data) {
  const salesData = {};

  Object.keys(manualTargetSales).forEach(month => {
    salesData[month] = { actual: 0, target: manualTargetSales[month] };
  });

  data.forEach(({ month, total_sales }) => {
    if (salesData[month]) {
      salesData[month].actual = total_sales;
    }
  });

  return salesData;
}

// Initialize and update charts
function initializeCharts(salesData, selectedMonth) {
  const months = Object.keys(salesData);

  // Destroy existing charts before creating new ones
  if (salesChart) salesChart.destroy();
  if (totalSalesChart) totalSalesChart.destroy();

  const ctx = document.getElementById('salesChart').getContext('2d');
  salesChart = new Chart(ctx, {
    type: 'bar',
    data: {
      labels: ["Total Income", "Target Income"],
      datasets: [{
        label: `${selectedMonth} Sales (Actual: ${formatCurrency(salesData[selectedMonth].actual)}, Target: ${formatCurrency(salesData[selectedMonth].target)})`,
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

  const totalSalesCtx = document.getElementById('totalSalesChart').getContext('2d');

  let totalActual = 0, totalTarget = 0;
  const cumulativeActual = months.map(month => {
    totalActual += salesData[month].actual;
    return totalActual;
  });

  const cumulativeTarget = months.map(month => {
    totalTarget += salesData[month].target;
    return totalTarget;
  });

  const actualPerMonth = months.map(month => salesData[month].actual);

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
        },
        {
          label: "Actual Sales per Month",
          data: actualPerMonth,
          borderColor: "#007bff",
          backgroundColor: "rgba(0, 123, 255, 0.2)",
          fill: false,
          borderDash: [5, 5],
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
  salesChart.data.datasets[0].label = `${selectedMonth} Sales (Actual: ${formatCurrency(salesData[selectedMonth].actual)}, Target: ${formatCurrency(salesData[selectedMonth].target)})`;
  salesChart.data.datasets[0].data = [salesData[selectedMonth].actual, salesData[selectedMonth].target];
  salesChart.update();
}

// Listen for year selection changes and fetch new data
document.getElementById('yearSelector').addEventListener('change', function () {
  const selectedYear = this.value;
  fetchSalesData(selectedYear);
});

// Fetch initial data with the default year
fetchSalesData(new Date().getFullYear());

