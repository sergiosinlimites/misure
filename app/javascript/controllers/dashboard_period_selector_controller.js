import { Controller } from "@hotwired/stimulus";

// Connects to data-controller="dashboard-period-selector"
export default class extends Controller {
  static targets = ["period", "customFields", "startDate", "endDate"];

  connect() {
    this.#syncCustomFields();
  }

  change() {
    this.#syncCustomFields();

    if (this.periodTarget.value !== "custom") {
      this.element.requestSubmit();
    }
  }

  submitCustom() {
    if (this.periodTarget.value === "custom" && this.#hasCompleteCustomRange()) {
      this.element.requestSubmit();
    }
  }

  #syncCustomFields() {
    if (!this.hasCustomFieldsTarget) return;

    this.customFieldsTarget.classList.toggle("hidden", this.periodTarget.value !== "custom");
  }

  #hasCompleteCustomRange() {
    return this.hasStartDateTarget &&
      this.hasEndDateTarget &&
      this.startDateTarget.value &&
      this.endDateTarget.value;
  }
}
