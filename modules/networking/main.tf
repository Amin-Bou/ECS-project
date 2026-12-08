resource "aws_vpc" "main" {
  cidr_block           = var.cidr_range_vpc
  enable_dns_hostnames = true
  enable_dns_support   = true
}

#SUBNETS

resource "aws_subnet" "subnet_public_1" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.cidr_subnet_public_1
  availability_zone = var.az1
  tags = {
    Name = "pub_sub_1"
  }
}

resource "aws_subnet" "subnet_public_2" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.cidr_subnet_public_2
  availability_zone = var.az2
  tags = {
    Name = "pub_sub_2"
  }
}

resource "aws_subnet" "subnet_private_1" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.cidr_subnet_private_1
  availability_zone = var.az1
  tags = {
    Name = "priv_sub_1"
  }
}

resource "aws_subnet" "subnet_private_2" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.cidr_subnet_private_2
  availability_zone = var.az2
  tags = {
    Name = "priv_sub_2"
  }
}

#IGW

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "igw"
  }
}

# resource "aws_internet_gateway_attachment" "igw_attachment" {
#   internet_gateway_id = aws_internet_gateway.igw.id
#   vpc_id              = aws_vpc.main.id
# } 
# The IGW attachment is not needed due to 
#flag in IGW resource quoting vpc id

#NATGW PUBLIC_1

resource "aws_nat_gateway" "nat_gw_pub_1" {
  allocation_id = aws_eip.nat_pub_1.id
  subnet_id     = aws_subnet.subnet_public_1.id

  tags = {
    Name = "gw NAT private 1"
  }

  depends_on = [aws_internet_gateway.igw]
}

resource "aws_eip" "nat_pub_1" {
  domain = "vpc"
}

#NATGW PUBLIC_2

resource "aws_nat_gateway" "nat_gw_pub_2" {
  allocation_id = aws_eip.nat_pub_2.id
  subnet_id     = aws_subnet.subnet_public_2.id

  tags = {
    Name = "gw NAT private 2"
  }

  depends_on = [aws_internet_gateway.igw]
}

resource "aws_eip" "nat_pub_2" {
  domain = "vpc"
}

#PUBLIC ROUTE TABLE

resource "aws_route_table" "rt_public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }


  tags = {
    Name = "public_route_table"
  }
}

resource "aws_route_table_association" "subnet_public_1" {
  subnet_id      = aws_subnet.subnet_public_1.id
  route_table_id = aws_route_table.rt_public.id
}

resource "aws_route_table_association" "subnet_public_2" {
  subnet_id      = aws_subnet.subnet_public_2.id
  route_table_id = aws_route_table.rt_public.id
}

#PRIVATE ROUTE TABLE - eu-west-2a

resource "aws_route_table" "rt_private_1" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat_gw_pub_1.id
  }


  tags = {
    Name = "private_route_table_2a"
  }
}

resource "aws_route_table_association" "subnet_private_1" {
  subnet_id      = aws_subnet.subnet_private_1.id
  route_table_id = aws_route_table.rt_private_1.id
}

#PRIVATE ROUTE TABLE - eu-west-2b

resource "aws_route_table" "rt_private_2" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat_gw_pub_2.id
  }


  tags = {
    Name = "private_route_table_2b"
  }
}

resource "aws_route_table_association" "subnet_private_2" {
  subnet_id      = aws_subnet.subnet_private_2.id
  route_table_id = aws_route_table.rt_private_2.id
}
