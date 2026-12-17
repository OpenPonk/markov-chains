# MC Diagram

The **MC Diagram** (Markov Chain) models discrete-time stochastic processes with states and weighted transition probabilities, and provides random simulation, predicted-path simulation, GraphML import/export, and a local web server view.

![MC Diagram Markov Weather example](../images/notation-markov-chains.png)

## Palette, Properties, and Quick-Create Adornments

| Palette Tool | Use | Key Properties |
| --- | --- | --- |
| **State** | Represents a state of the Markov chain (circle). | **Name** (for example, `sunny`, `cloudy`, `rainy`). |
| **Transition** | Directed edge between states (including self-loops). | **Name** (transition probability such as `0.6`, `0.3`, `0.1`; outgoing probabilities from each state should sum to `1.0`). |

**Quick-create adornments:** Select a state to show small icon buttons next to its border for quickly creating a transition or another state.

## Notation-Specific Tools and Workflows

- **Random Simulation:**
  - Click **Model → Open Simulator** to simulate random walks according to transition probabilities.
  - Set the number of **Steps** and **Idle [s]:** delay between steps, click **Start**, and control execution with **Run**, **Next**, **Back**, **Pause**, **Resume**, **Stop**, and **Reset**.
  - The **States / Enterings** table tracks how many times each state has been visited.
- **Predicted Simulation:**
  - Click **Model → Open Predicted Simulation** to replay a specific sequence of transitions entered in **Input:** (with configurable **Separated by:** delimiter) and inspect how the chain steps through it.
- **GraphML Export and Import:**
  - Click **Model → Export as GraphML...** to save the Markov chain to a `.graphml` (or `.xml`) file.
  - Click **Model → Import from GraphML...** to load a Markov chain from a GraphML file into the active editor; OpenPonk refreshes the **Project Tree**, displays all elements, and runs the default layout.
- **Local Web Server:**
  - Click **Model → Launch Server** to start a local HTTP server on port `8080` serving the active Markov chain view.

For general editing, waypoints, layouts, and PNG/SVG/PDF export, see [Working with Diagrams](../working-with-diagrams.md) and [Saving and Exporting](../saving-and-exporting.md).

## Built-In Examples

Open an example directly inside OpenPonk, or select **MC Diagram** under **Quick Start** in **OpenPonk Project Browser**:

- [Open Markov Weather](openponk://template/OPMcPlugin/Markov%20Weather) — Compact 3-state weather model (`sunny`, `cloudy`, `rainy`) with self-loops and transition probabilities.
- [Open Markov Chain](openponk://template/OPMcPlugin/Markov%20Chain) — Larger multi-state Markov chain example.
