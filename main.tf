terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  backend "s3" {
    bucket = "la-huella-remote-state"
    key    = "terraform/state"
    region = "eu-west-1"

    access_key = "test"
    secret_key = "test"

    endpoints = {
      s3 = "http://midominio.local"
    }

    skip_credentials_validation = true
    skip_requesting_account_id  = true
    skip_s3_checksum            = true
    use_path_style              = true
  }
}

# Configure the AWS Provider
provider "aws" {
  region     = "eu-west-1"
  access_key = "test"
  secret_key = "test"
  s3_use_path_style = true   
  skip_credentials_validation = true
  skip_requesting_account_id  = true

  endpoints {
    s3 = "http://midominio.local"
    dynamodb = "http://midominio.local"
    sqs = "http://midominio.local"
    cloudwatch = "http://midominio.local"
    logs       = "http://midominio.local"
  }
}

resource "aws_s3_bucket" "la_huella_sentiment_reports" {
  bucket = "la-huella-sentiment-reports"
}

resource "aws_s3_bucket" "la_huella_uploads" {
  bucket = "la-huella-uploads"
}

resource "aws_dynamodb_table" "la_huella_comments" {
  name           = "la-huella-comments"
  billing_mode   = "PROVISIONED"
  read_capacity  = 5
  write_capacity = 5
  hash_key       = "id"

  attribute {
    name = "id"
    type = "S"
  }

  attribute {
    name = "productId"
    type = "S"
  }

  attribute {
    name = "createdAt"
    type = "S"
  }

  global_secondary_index {
    name            = "ProductIndex"
    hash_key        = "productId"
    range_key       = "createdAt"
    projection_type = "ALL"
    read_capacity   = 5
    write_capacity  = 5
  }
}

resource "aws_dynamodb_table" "la_huella_products" {
  name           = "la-huella-products"
  billing_mode   = "PROVISIONED"
  read_capacity  = 5
  write_capacity = 5
  hash_key       = "id"

  attribute {
    name = "id"
    type = "S"
  }

  attribute {
    name = "category"
    type = "S"
  }

  global_secondary_index {
    name            = "CategoryIndex"
    hash_key        = "category"
    projection_type = "ALL"
    read_capacity   = 5
    write_capacity  = 5
  }
}

resource "aws_dynamodb_table" "la_huella_analytics" {
  name           = "la-huella-analytics"
  billing_mode   = "PROVISIONED"
  read_capacity  = 5
  write_capacity = 5
  hash_key       = "id"
  range_key      = "date"

  attribute {
    name = "id"
    type = "S"
  }

  attribute {
    name = "date"
    type = "S"
  }
}
resource "aws_sqs_queue" "la_huella_processing_queue" {
  name = "la-huella-queue"
}

resource "aws_sqs_queue" "la_huella_notifications_queue" {
  name = "la-huella-notifications-queue"
}

resource "aws_cloudwatch_log_group" "la_huella_aplication" {
  name = "la-huella-application"
}