// import { Controller } from "@hotwired/stimulus";
// import Chart from "chart.js/auto";

// // Function to format numbers with commas
// const formatCurrency = (num) => `₱${num.toLocaleString()}`;

// export default class extends Controller {
//   static targets = ["yearSelector", "monthSelector", "salesChart", "totalSalesChart"];

//   connect() {
//     this.salesChart = null;
//     this.totalSalesChart = null;
//     this.monthlyTargetSales = {}; // Store monthly targets

//     this.fetchTarget(); // Fetch target first, then sales data
//   }

//   async fetchTarget() {
//     try {
//       const response = await fetch("/api/life/agent_targets");
//       if (!response.ok) throw new Error("Failed to fetch target data");

//       const data = await response.json();
//       const targetPremium = data.target_premium;
//       const monthlyTarget = targetPremium / 12;

//       // Populate monthlyTargetSales
//       this.monthlyTargetSales = {
//         January: monthlyTarget, February: monthlyTarget, March: monthlyTarget, April: monthlyTarget,
//         May: monthlyTarget, June: monthlyTarget, July: monthlyTarget, August: monthlyTarget,
//         September: monthlyTarget, October: monthlyTarget, November: monthlyTarget, December: monthlyTarget
//       };

//       console.log("Monthly Target Sales:", this.monthlyTargetSales);
//       this.fetchSalesData(new Date().getFullYear());

//     } catch (error) {
//       console.error("Error fetching target data:", error);
//     }
//   }

//   async fetchSalesData(year) {
//     try {
//       const response = await fetch(`/api/life/agent_sales/monthly_sales?year=${year}`);
//       if (!response.ok) throw new Error("Failed to fetch sales data");

//       const data = await response.json();
//       const salesData = this.initializeSalesData(data);

//       // Reset and populate month selector
//       this.monthSelectorTarget.innerHTML = "";
//       Object.keys(this.monthlyTargetSales).forEach((month) => {
//         const option = document.createElement("option");
//         option.value = month;
//         option.textContent = month;
//         this.monthSelectorTarget.appendChild(option);
//       });

//       this.monthSelectorTarget.value = "January";
//       this.initializeCharts(salesData, "January");

//     } catch (error) {
//       console.error("Error fetching sales data:", error);
//     }
//   }

//   initializeSalesData(data) {
//     const salesData = {};

//     Object.keys(this.monthlyTargetSales).forEach((month) => {
//       salesData[month] = { actual: 0, target: this.monthlyTargetSales[month] };
//     });

//     data.forEach(({ month, total_sales }) => {
//       if (salesData[month]) {
//         salesData[month].actual = total_sales;
//       }
//     });

//     return salesData;
//   }

//   initializeCharts(salesData, selectedMonth) {
//     const months = Object.keys(salesData);

//     if (this.salesChart) this.salesChart.destroy();
//     if (this.totalSalesChart) this.totalSalesChart.destroy();

//     // Sales Chart (Bar Chart)
//     const ctx = this.salesChartTarget.getContext("2d");
//     this.salesChart = new Chart(ctx, {
//       type: "bar",
//       data: {
//         labels: ["Total Income", "Target Income"],
//         datasets: [{
//           label: `${selectedMonth} Sales (Actual: ${formatCurrency(salesData[selectedMonth].actual)}, Target: ${formatCurrency(salesData[selectedMonth].target)})`,
//           data: [salesData[selectedMonth].actual, salesData[selectedMonth].target],
//           backgroundColor: ["#28a745", "#ffc107"],
//           borderWidth: 1
//         }]
//       },
//       options: {
//         responsive: true,
//         maintainAspectRatio: false,
//         scales: { y: { beginAtZero: true } }
//       }
//     });

//     // Total Sales Chart (Line Chart)
//     const totalSalesCtx = this.totalSalesChartTarget.getContext("2d");
//     let totalActual = 0, totalTarget = 0;
//     const cumulativeActual = months.map((month) => (totalActual += salesData[month].actual));
//     const cumulativeTarget = months.map((month) => (totalTarget += salesData[month].target));
//     const actualPerMonth = months.map((month) => salesData[month].actual);

//     this.totalSalesChart = new Chart(totalSalesCtx, {
//       type: "line",
//       data: {
//         labels: months,
//         datasets: [
//           {
//             label: "Total Actual Sales",
//             data: cumulativeActual,
//             borderColor: "#28a745",
//             backgroundColor: "rgba(40, 167, 69, 0.2)",
//             fill: true,
//             tension: 0.3
//           },
//           {
//             label: "Total Target Sales",
//             data: cumulativeTarget,
//             borderColor: "#ffc107",
//             backgroundColor: "rgba(255, 193, 7, 0.2)",
//             fill: true,
//             tension: 0.3
//           },
//           {
//             label: "Actual Sales per Month",
//             data: actualPerMonth,
//             borderColor: "#007bff",
//             backgroundColor: "rgba(0, 123, 255, 0.2)",
//             fill: false,
//             borderDash: [5, 5],
//             tension: 0.3
//           }
//         ]
//       },
//       options: {
//         responsive: true,
//         maintainAspectRatio: false,
//         scales: { y: { beginAtZero: true } }
//       }
//     });
//   }

//   updateSalesChart(event) {
//     const selectedMonth = event.target.value;
//     const salesData = this.initializeSalesData([]);

//     this.salesChart.data.datasets[0].label = `${selectedMonth} Sales (Actual: ${formatCurrency(salesData[selectedMonth].actual)}, Target: ${formatCurrency(salesData[selectedMonth].target)})`;
//     this.salesChart.data.datasets[0].data = [salesData[selectedMonth].actual, salesData[selectedMonth].target];
//     this.salesChart.update();
//   }

//   changeYear(event) {
//     const selectedYear = event.target.value;
//     this.fetchSalesData(selectedYear);
//   }
// };
