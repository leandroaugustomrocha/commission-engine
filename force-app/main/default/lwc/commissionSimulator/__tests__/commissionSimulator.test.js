import { createElement } from "lwc";
import CommissionSimulator from "c/commissionSimulator";
import simulate from "@salesforce/apex/CommissionSimulatorController.simulate";

jest.mock(
  "@salesforce/apex/CommissionSimulatorController.simulate",
  () => ({ default: jest.fn() }),
  {
    virtual: true
  }
);
jest.mock("@salesforce/i18n/currency", () => ({ default: "BRL" }), {
  virtual: true
});

// Waits for pending promises (Apex mock + re-render); the rule targets component code, not tests
// eslint-disable-next-line @lwc/lwc/no-async-operation
const flushPromises = () => new Promise((resolve) => setTimeout(resolve, 0));

const byId = (element, id) =>
  element.shadowRoot.querySelector(`[data-id="${id}"]`);

function render() {
  const element = createElement("c-commission-simulator", {
    is: CommissionSimulator
  });
  document.body.appendChild(element);
  return element;
}

async function typeAmount(element, value) {
  const input = byId(element, "amount");
  input.value = value;
  input.dispatchEvent(new CustomEvent("change"));
  await Promise.resolve();
}

async function setCloseDate(element, value) {
  const input = byId(element, "closeDate");
  input.value = value;
  input.dispatchEvent(new CustomEvent("change"));
  await Promise.resolve();
}

async function simulateWith(element, amount) {
  await typeAmount(element, amount);
  byId(element, "simulate").click();
  await flushPromises();
}

describe("c-commission-simulator", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  it("renders the card with the simulate button disabled", () => {
    const element = render();

    expect(element.shadowRoot.querySelector("lightning-card").title).toBe(
      "Simulador de comissão"
    );
    expect(byId(element, "simulate").disabled).toBe(true);
    expect(byId(element, "closeDate").value).toMatch(/^\d{4}-\d{2}-\d{2}$/);
  });

  it("keeps the button disabled for zero or negative amounts", async () => {
    const element = render();

    await typeAmount(element, "0");
    expect(byId(element, "simulate").disabled).toBe(true);

    await typeAmount(element, "-10");
    expect(byId(element, "simulate").disabled).toBe(true);
  });

  it("enables the button with a valid amount", async () => {
    const element = render();

    await typeAmount(element, "1000");

    expect(byId(element, "simulate").disabled).toBe(false);
  });

  it("calls simulate with the amount and close date", async () => {
    simulate.mockResolvedValue({ hasCommission: false, message: "x" });
    const element = render();
    await setCloseDate(element, "2026-06-15");

    await simulateWith(element, "1000.50");

    expect(simulate).toHaveBeenCalledTimes(1);
    expect(simulate).toHaveBeenCalledWith({
      amount: 1000.5,
      closeDate: "2026-06-15"
    });
  });

  it("shows the formatted result when there is a commission", async () => {
    simulate.mockResolvedValue({
      hasCommission: true,
      amount: 50,
      rate: 5,
      minAmount: 0,
      maxAmount: 5000
    });
    const element = render();

    await simulateWith(element, "1000");

    expect(byId(element, "result")).not.toBeNull();
    const amount = byId(element, "commission-amount");
    expect(amount.value).toBe(50);
    expect(amount.formatStyle).toBe("currency");
    expect(amount.currencyCode).toBe("BRL");
    expect(byId(element, "rate").value).toBe(5);
    expect(byId(element, "band-min").value).toBe(0);
    expect(byId(element, "band-max").value).toBe(5000);
    expect(byId(element, "no-commission")).toBeNull();
    expect(byId(element, "error")).toBeNull();
  });

  it("shows an open-ended band when the rule has no max amount", async () => {
    simulate.mockResolvedValue({
      hasCommission: true,
      amount: 50,
      rate: 5,
      minAmount: 0,
      maxAmount: null
    });
    const element = render();

    await simulateWith(element, "1000");

    expect(byId(element, "band-max")).toBeNull();
    expect(byId(element, "result").textContent).toContain("em diante");
  });

  it("shows the service message when there is no commission", async () => {
    simulate.mockResolvedValue({
      hasCommission: false,
      message: "Você não tem plano de comissão vigente nessa data."
    });
    const element = render();

    await simulateWith(element, "1000");

    expect(byId(element, "no-commission").textContent).toBe(
      "Você não tem plano de comissão vigente nessa data."
    );
    expect(byId(element, "result")).toBeNull();
  });

  it("shows the error message when the call fails", async () => {
    simulate.mockRejectedValue({
      body: { message: "Informe um valor maior que zero." }
    });
    const element = render();

    await simulateWith(element, "1000");

    expect(byId(element, "error").textContent).toBe(
      "Informe um valor maior que zero."
    );
    expect(byId(element, "result")).toBeNull();
  });

  it("shows a generic error when the failure has no message", async () => {
    simulate.mockRejectedValue(new Error("network"));
    const element = render();

    await simulateWith(element, "1000");

    expect(byId(element, "error").textContent).toBe(
      "Não foi possível simular a comissão. Tente novamente."
    );
  });

  it("shows the spinner during the call and hides it afterwards", async () => {
    let resolveCall;
    simulate.mockReturnValue(
      new Promise((resolve) => {
        resolveCall = resolve;
      })
    );
    const element = render();
    await typeAmount(element, "1000");

    byId(element, "simulate").click();
    await Promise.resolve();
    expect(byId(element, "spinner")).not.toBeNull();
    expect(byId(element, "simulate").disabled).toBe(true);

    resolveCall({ hasCommission: false, message: "x" });
    await flushPromises();
    expect(byId(element, "spinner")).toBeNull();
  });
});
