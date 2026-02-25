# Cafe Concurrency Simulation

A multi-threaded simulation of a cafe's supply chain and order processing system, written in Ada. This project was developed to demonstrate advanced concurrent programming techniques, task synchronization, and deadlock prevention in a highly parallel environment.

## Technologies and Concepts

1. **Language:** Ada (Ada 95/2012 standards)
2. **Concurrency Model:** Ada Tasks, Entries, and Rendezvous mechanisms
3. **Core Concepts:** Selective waits, timeouts, asynchronous task communication, and resource balancing

## Implemented Features

The application replaces the standard producer-consumer template with a custom cafe thematic simulation. It implements the following advanced synchronization requirements:

1. **Selective Synchronization:** Utilizes selective wait statements alongside timeout mechanisms to prevent infinite blocking during task rendezvous.
2. **Edge Case Handling:** Ensures that consumers actively retry their orders instead of receiving an invalid empty assembly.
3. **Delivery Failures:** Implements logic to handle situations where a producer is unable to deliver a product to the buffer due to capacity constraints.
4. **Deadlock Prevention:** Incorporates strict tasking protocols to actively prevent deadlocks across all active entities.
5. **Supply Balancing:** Features dynamic buffer balancing algorithms to ensure smooth operations and prevent resource starvation.
6. **Charity Event Background Task:** Includes a dedicated background task representing a charity event.
7. **Randomized Philanthropy:** The charity task dynamically generates a random variable representing a goodness level to trigger events.
8. **Stock Reduction:** Upon triggering the event, a specific procedure is executed, which accurately simulates a donation by halving the quantity of every product currently in storage.

## Setup and Compilation

To compile and run this simulation, you need an Ada compiler, typically provided by the GNAT toolchain.

1. Clone the repository to your local machine.
2. Navigate to the project directory in your terminal.
3. Compile the source code using the GNAT compiler:
   `gnatmake simulation.adb`
4. Run the compiled executable:
   `./simulation`
