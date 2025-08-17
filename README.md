# The Ephemeral DevOps Pipeline: Building for Self-Destruction

This repository contains the implementation of an "Ephemeral DevOps Pipeline," a novel approach to infrastructure management rooted in the principle of planned self-destruction and continuous recreation. By embracing impermanence, this ChaosSecOps-driven methodology forces extreme automation, enhances resilience, proactively mitigates security vulnerabilities, and fosters a culture of continuous improvement.

This project provides all the necessary code and configuration to deploy a self-destructing infrastructure on AWS, orchestrated by a Jenkins CI/CD pipeline.

---

## 🏛️ Core Concepts

This pipeline is built upon several foundational principles:

* **Ephemeral Philosophy**: The core idea is that all components of the environment—infrastructure, applications, and even the pipeline itself—are designed to be temporary. Environments are regularly and automatically destroyed and recreated from scratch.
* **ChaosSecOps**: This extends Chaos Engineering principles into security by deliberately injecting faults or simulating attacks in a controlled manner to identify weaknesses in security controls and improve resilience.
* **Infrastructure as Code (IaC)**: The entire infrastructure, including servers, networks, and databases, is defined and managed using declarative configuration files. This is the foundation of the ephemeral approach, ensuring consistent and repeatable provisioning.
* **Immutable Infrastructure**: Once infrastructure components are deployed, they are never modified in place. Any change, no matter how small, requires a complete rebuild of the component or the entire environment, which eliminates configuration drift.

---

## 🏗️ Architecture Overview

The pipeline integrates six primary components to achieve its automated, self-destructing workflow:

1.  **Source Code Repository (Git)**: Acts as the single source of truth for all application code, IaC definitions (Terraform), and pipeline configurations (Jenkinsfile).
2.  **CI/CD Pipeline (Jenkins)**: Automates the entire software delivery process, from code commit to deployment. It orchestrates the builds, tests, security scans, and infrastructure changes, and it is responsible for triggering the self-destruction mechanism.
3.  **Infrastructure as Code (Terraform)**: Defines the AWS infrastructure, including VPCs, subnets, EC2 instances, and IAM roles. All resources meant to be part of the ephemeral cycle are identified with a specific tag (e.g., `Environment = "ephemeral"`).
4.  **Secrets Management (HashiCorp Vault, AWS Secrets)**: Securely stores and dynamically injects sensitive information like API keys and database credentials at runtime, avoiding hardcoded secrets.
5.  **Scheduled Tasks (AWS Lambda)**: An AWS Lambda function contains the logic to automatically destroy the AWS resources tagged as ephemeral. This function is triggered on a regular schedule (e.g., daily) by a CloudWatch Event.
6.  **Monitoring & Alerting (CloudWatch, Prometheus)**: Provides real-time visibility into the health, performance, and security of the environment, triggering alerts when anomalies are detected.



---

## 🛠️ Instructions

### Prerequisites

* An **AWS Account** with IAM user credentials configured locally for the AWS CLI.
* **Terraform** installed on your local machine.
* A running **Jenkins** server with the necessary plugins (e.g., Pipeline, Git, AWS Pipeline).
* **Git** installed and configured.

### Step 1: Configure AWS Infrastructure with Terraform

The Terraform code in this repository will provision a basic AWS environment, including a VPC, subnet, and an EC2 instance.

1.  **Navigate to the Terraform directory**:
    ```bash
    cd terraform
    ```

2.  **Initialize Terraform**: This will download the necessary provider plugins.
    ```bash
    terraform init
    ```

3.  **Create an execution plan**: This command lets you preview the changes Terraform will make.
    ```bash
    terraform plan
    ```

4.  **Apply the configuration**: This will create the AWS resources. Confirm the action by typing `yes`.
    ```bash
    terraform apply
    ```
    All resources created will be tagged with `Environment = "ephemeral"`, which is crucial for the automated destruction step.

### Step 2: Set Up the AWS Lambda Destruction Function

This serverless function finds and terminates all AWS resources tagged as ephemeral.

1.  **Create an IAM Role for Lambda**: In the AWS Console, create a new IAM role that the Lambda function will use. It needs permissions to describe and terminate EC2 instances (and any other resources you add). Adhere to the **principle of least privilege** by only granting the minimum necessary permissions.
2.  **Create the Lambda Function**:
    * In the AWS Lambda console, create a new function from scratch.
    * Choose a name (e.g., `ephemeral_cleanup_function`) and select a Python runtime.
    * For **Permissions**, attach the IAM role you created in the previous step.
3.  **Add the Code**: Copy the code from `lambda/ephemeral_cleanup.py` and paste it into the Lambda function's code editor.
4.  **Configure Environment Variables**: In the function's configuration, add an environment variable with the key `ENVIRONMENT_TAG` and the value `ephemeral`. This allows the script to be flexible without hardcoding the tag.
5.  **Set up a Trigger**:
    * In the Lambda function's designer, click **Add trigger**.
    * Select **EventBridge (CloudWatch Events)**.
    * Create a new rule and define a schedule (e.g., a cron expression like `cron(0 5 * * ? *)` to run daily at 5 AM UTC). This automates the cleanup cycle.

### Step 3: Configure the Jenkins Pipeline

The `Jenkinsfile` defines the entire CI/CD workflow, from building the infrastructure to triggering its destruction.

1.  **Install Jenkins Plugins**: Ensure your Jenkins server has the `Pipeline`, `Git`, `Workspace Cleanup`, and `AWS Steps` plugins installed.
2.  **Add AWS Credentials to Jenkins**:
    * In Jenkins, go to `Manage Jenkins` > `Credentials`.
    * Add a new global credential of the type "AWS Credentials" with your AWS Access Key ID and Secret Access Key. Give it a descriptive ID (e.g., `aws-credentials`).
3.  **Create the Jenkins Pipeline Job**:
    * Create a new "Pipeline" job in Jenkins.
    * In the **Pipeline** section, select "Pipeline script from SCM".
    * For **SCM**, choose "Git" and enter the URL of your forked repository.
    * The **Script Path** should be `jenkins/Jenkinsfile`.
4.  **Update the Jenkinsfile**: You must update two variables in the `jenkins/Jenkinsfile` before running it:
    * `LAMBDA_FUNCTION_NAME`: Change `'Your-Lambda-Function-Name'` to the actual name of the Lambda function you created.
    * `git`: In the 'Checkout' stage, replace `'https://github.com/your-repo/your-project.git'` with your repository's URL.

### Step 4: Run the Pipeline

Trigger the Jenkins pipeline manually for the first time by clicking **Build Now**. A push to the repository will also trigger it automatically. The pipeline will execute the following stages:

1.  **Checkout**: Clones the source code from your Git repository.
2.  **Terraform Init, Plan, & Apply**: Provisions or updates the infrastructure on AWS.
3.  **Security Scan & Application Tests**: Placeholder stages where you would integrate tools like OWASP ZAP and run your application's test suites.
4.  **Self Destruct**: Asynchronously invokes the AWS Lambda function to initiate the cleanup of the environment created in a previous run. The use of `invocation-type Event` ensures the pipeline doesn't wait for the Lambda to finish, speeding up the process.
5.  **Post**: A final stage that cleans up the Jenkins workspace.