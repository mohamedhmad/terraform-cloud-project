#!/usr/bin/env bash
# Tests obligatoires (section 22) - resultats dans docs/tests/
cd "$(dirname "$0")/../environments/dev"
T=../../docs/tests
URL=$(terraform output -raw alb_url); ASG=$(terraform output -raw asg_name)
TG=$(terraform output -raw target_group_arn); DB=$(terraform output -raw db_endpoint)
B=cloud5-tfstate-$(aws sts get-caller-identity --query Account --output text)
hit(){ curl -s -m 5 -w ' HTTP%{http_code}' "$URL" | tr -d '\n' | sed -E 's/.*Instance ID<\/td><td><b>([^<]+).*Zone<\/td><td><b>([^<]+).* (HTTP[0-9]+)$/\3 \1 \2/;s/^.* (HTTP000)$/\1 ECHEC/'; echo; }

terraform output -no-color > $T/06-outputs.txt
{ echo "\$ aws elbv2 describe-target-health"; aws elbv2 describe-target-health --target-group-arn $TG --query 'TargetHealthDescriptions[].[Target.Id,Target.AvailabilityZone,TargetHealth.State]' --output table; } > $T/07-targets.txt

{ echo "\$ 20 requetes sur $URL"; for i in $(seq 1 20); do printf '%2d  ' $i; hit; sleep 0.4; done | tee /tmp/r; echo; echo "Instances distinctes :"; awk '{print $3, $4}' /tmp/r | sort | uniq -c; } > $T/08-repartition.txt

V=$(aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names $ASG --query 'AutoScalingGroups[0].Instances[0].InstanceId' --output text)
{ echo "\$ aws ec2 stop-instances --instance-ids $V"; aws ec2 stop-instances --instance-ids $V --query 'StoppingInstances[0].[InstanceId,CurrentState.Name]' --output text; echo; echo "40 requetes (1 toutes les 2 s) pendant la panne :"; ok=0; for i in $(seq 1 40); do r=$(hit); echo "$(date +%T) $r"; [[ $r == HTTP200* ]] && ok=$((ok+1)); sleep 2; done; echo; echo "Reponses 200 : $ok / 40"; } > $T/09-panne.txt
for i in $(seq 1 30); do h=$(aws elbv2 describe-target-health --target-group-arn $TG --query "length(TargetHealthDescriptions[?TargetHealth.State=='healthy'])" --output text); [ "$h" -ge 2 ] && [ "$(aws ec2 describe-instances --instance-ids $V --query 'Reservations[0].Instances[0].State.Name' --output text)" != running ] && break; sleep 15; done
{ echo "\$ aws autoscaling describe-scaling-activities"; aws autoscaling describe-scaling-activities --auto-scaling-group-name $ASG --max-items 3 --query 'Activities[].[StartTime,StatusCode,Description]' --output table; echo; aws elbv2 describe-target-health --target-group-arn $TG --query 'TargetHealthDescriptions[].[Target.Id,Target.AvailabilityZone,TargetHealth.State]' --output table; } > $T/10-panne-remplacement.txt

aws autoscaling set-desired-capacity --auto-scaling-group-name $ASG --desired-capacity 3
for i in $(seq 1 30); do h=$(aws elbv2 describe-target-health --target-group-arn $TG --query "length(TargetHealthDescriptions[?TargetHealth.State=='healthy'])" --output text); [ "$h" -ge 3 ] && break; sleep 15; done
{ echo "\$ aws autoscaling set-desired-capacity --desired-capacity 3"; aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names $ASG --query 'AutoScalingGroups[0].{Min:MinSize,Max:MaxSize,Desired:DesiredCapacity}' --output table; aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names $ASG --query 'AutoScalingGroups[0].Instances[].[InstanceId,AvailabilityZone,LifecycleState,HealthStatus]' --output table; } > $T/11-autoscaling.txt
touch /tmp/AS3_READY; sleep 90
aws autoscaling set-desired-capacity --auto-scaling-group-name $ASG --desired-capacity 2

{ echo "Endpoint : $DB"; echo; echo "\$ getent hosts $DB  (adresse privee attendue)"; getent hosts $DB; echo; echo "\$ timeout 8 bash -c '</dev/tcp/$DB/3306'  (depuis Internet)"; timeout 8 bash -c "</dev/tcp/$DB/3306" 2>&1 && echo "CONNEXION OUVERTE" || echo "ECHEC : connexion refusee/expiree -> base inaccessible depuis Internet"; echo; aws rds describe-db-instances --db-instance-identifier cloud5-dev-db --query 'DBInstances[0].{Public:PubliclyAccessible,Chiffre:StorageEncrypted,MultiAZ:MultiAZ,SubnetGroup:DBSubnetGroup.DBSubnetGroupName,Statut:DBInstanceStatus}' --output table; } > $T/12-securite-db.txt 2>&1

{ echo "Bucket d'etat : $B"; aws s3api get-bucket-versioning --bucket $B; aws s3api get-bucket-encryption --bucket $B; aws s3api get-public-access-block --bucket $B; aws s3 ls s3://$B --recursive; } > $T/13-backend.txt 2>&1
echo TESTS_DONE > $T/zz-done.txt
