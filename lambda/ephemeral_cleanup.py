import boto3
import os

def lambda_handler(event, context):
    ec2 = boto3.client('ec2')
    cloudformation = boto3.client('cloudformation')

    # Get environment tag. This allows targeting specific stacks.
    environment_tag = os.environ.get('ENVIRONMENT_TAG', 'ephemeral')

    # Terminate EC2 Instances
    instances = ec2.describe_instances(
        Filters=[
            {'Name': 'tag:Environment', 'Values': [environment_tag]},
            {'Name': 'instance-state-name', 'Values': ['running', 'pending', 'stopping', 'stopped']}
        ]
    )
    instance_ids = [instance['InstanceId'] for reservation in instances['Reservations'] for instance in reservation['Instances']]

    if instance_ids:
        ec2.terminate_instances(InstanceIds=instance_ids)
        print(f"Terminated instances: {instance_ids}")

    # Delete CloudFormation Stacks (if using CloudFormation)
    stacks = cloudformation.describe_stacks()['Stacks']
    for stack in stacks:
        if 'Tags' in stack:
            for tag in stack['Tags']:
                if tag['Key'] == 'Environment' and tag['Value'] == environment_tag:
                    cloudformation.delete_stack(StackName=stack['StackName'])
                    print(f"Deleted stack: {stack['StackName']}")

    # Add logic to delete other resources as needed (e.g., S3 buckets, RDS instances, etc.)
    # Be VERY careful when deleting persistent data stores. Ensure backups are in place.

    return {
        'statusCode': 200,
        'body': 'Ephemeral environment cleanup initiated.'
    }