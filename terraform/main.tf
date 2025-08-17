# Configure the AWS Provider
provider "aws" {
  region = "us-east-1"
}

# Define a VPC
resource "aws_vpc" "main" {
  cidr_block = "10.0.0.0/16"
  tags = {
    Name        = "ephemeral-vpc"
    Environment = "ephemeral" # Tag for identification
  }
}

# Define a subnet
resource "aws_subnet" "main" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.1.0/24"
  availability_zone = "us-east-1a"
  tags = {
    Name        = "ephemeral-subnet"
    Environment = "ephemeral" # Tag for identification
  }
}

# Define an EC2 instance
resource "aws_instance" "example" {
  ami           = "ami-0c55b159cbfafe1f0" # Example AMI (Amazon Linux 2) - Use a recent, secure AMI
  instance_type = "t2.micro"      # Choose an appropriate instance type
  subnet_id     = aws_subnet.main.id
  tags = {
    Name        = "ephemeral-instance"
    Environment = "ephemeral" # Tag for identification
  }
  # In a real-world scenario, destruction would be handled by the Lambda function
  # and not a user_data script. This is for demonstration only.
}

# Define IAM Role (with least privilege)
resource "aws_iam_role" "example_role" {
  name = "ephemeral-instance-role"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17",
    Statement = [
      {
        Action    = "sts:AssumeRole",
        Effect    = "Allow",
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })
}

# Define IAM role policy attachment (example using LEAST PRIVILEGE in production)
resource "aws_iam_role_policy_attachment" "example_attachment" {
  role       = aws_iam_role.example_role.name
  # Attach only the necessary policies. This is an example; use more restrictive policies.
  # This policy is a best practice for allowing management via AWS Systems Manager
  # instead of opening SSH ports.
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}