# Deployment Script Execution Order

This document outlines the correct order to run the deployment and setup scripts.

## Step-by-Step Execution Order

### Step 1: Initial Deployment (First Time Only)

Run the main deployment script. This handles everything:

```powershell
.\deploy.ps1
```

**What this does:**
- ✅ Checks prerequisites (AWS CLI, Java, Maven)
- ✅ Verifies AWS credentials
- ✅ Builds all Lambda functions (calls `build.ps1` internally)
- ✅ Creates S3 bucket for Lambda deployment
- ✅ Uploads Lambda packages to S3
- ✅ Deploys CloudFormation stack (creates all AWS resources)
- ✅ Updates Lambda functions with real code
- ✅ Displays stack outputs (API Gateway URL, Knowledge Base ID, etc.)

**Time required:** 10-15 minutes (mostly waiting for CloudFormation)

**Note:** You don't need to run `build.ps1` separately - `deploy.ps1` handles it automatically.

---

### Step 2: Knowledge Base Setup (After Deployment)

After the deployment completes, set up your knowledge base:

#### 2a. Upload Documents

```powershell
.\setup-knowledge-base.ps1 -DocumentPath "path/to/your/document.pdf"
```

You can upload multiple documents:
```powershell
.\setup-knowledge-base.ps1 -DocumentPath "documents/module1.pdf"
.\setup-knowledge-base.ps1 -DocumentPath "documents/module2.pdf"
.\setup-knowledge-base.ps1 -DocumentPath "documents/glossary.pdf"
```

#### 2b. Sync Knowledge Base

After uploading documents, sync to index them:

```powershell
.\setup-knowledge-base.ps1 -SyncOnly
```

**Time required:** 2-10 minutes depending on document size and quantity

#### 2c. Check Sync Status (Optional)

Monitor the sync progress:

```powershell
.\setup-knowledge-base.ps1 -GetStatus
```

#### 2d. List Uploaded Documents (Optional)

View all documents in the knowledge base:

```powershell
.\setup-knowledge-base.ps1 -ListDocuments
```

---

### Step 3: Configure Frontend

1. Open `frontend/index.html` in a web browser
2. Enter the API Gateway URL when prompted (from Step 1 output)
3. Or manually edit `frontend/api-client.js`:

```javascript
apiClient.setApiUrl('https://YOUR-API-GATEWAY-URL/prod');
```

---

## Quick Reference: Complete Workflow

```powershell
# 1. Deploy everything
.\deploy.ps1

# 2. Upload documents (repeat for each document)
.\setup-knowledge-base.ps1 -DocumentPath "document1.pdf"
.\setup-knowledge-base.ps1 -DocumentPath "document2.pdf"

# 3. Sync knowledge base
.\setup-knowledge-base.ps1 -SyncOnly

# 4. Verify status
.\setup-knowledge-base.ps1 -GetStatus

# 5. Open frontend/index.html and enter API Gateway URL
```

---

## Subsequent Deployments

### Updating Lambda Code Only

If you only changed Lambda function code:

```powershell
.\deploy.ps1 -SkipStackDeploy
```

This will:
- Build Lambda functions
- Upload to S3
- Update Lambda functions
- Skip CloudFormation deployment

### Updating CloudFormation Stack

If you changed infrastructure (CloudFormation template):

```powershell
.\deploy.ps1 -UpdateOnly
```

This will:
- Build and upload Lambda functions
- Update the CloudFormation stack
- Update Lambda functions with new code

### Rebuilding Only

If you just want to rebuild Lambda functions:

```powershell
.\build.ps1
```

Or use deploy script with stack deployment skipped:

```powershell
.\deploy.ps1 -SkipStackDeploy -SkipBuild:$false
```

---

## Troubleshooting Order

If something goes wrong, check in this order:

1. **Prerequisites**: Verify AWS CLI, Java, Maven are installed
2. **AWS Credentials**: Run `aws sts get-caller-identity`
3. **Build Issues**: Run `.\build.ps1` separately to isolate build problems
4. **Stack Issues**: Check CloudFormation console for stack errors
5. **Lambda Issues**: Check CloudWatch Logs for Lambda function errors
6. **Knowledge Base Issues**: Run `.\setup-knowledge-base.ps1 -GetStatus`

---

## Script Dependencies

```
deploy.ps1
  ├── build.ps1 (called automatically)
  └── infrastructure/cloudformation-template.yaml

setup-knowledge-base.ps1
  └── Requires: deploy.ps1 to be run first (needs stack to exist)
```

---

## Summary

**First Time Setup:**
1. `deploy.ps1` → Deploy infrastructure
2. `setup-knowledge-base.ps1 -DocumentPath` → Upload documents
3. `setup-knowledge-base.ps1 -SyncOnly` → Sync knowledge base
4. Configure frontend with API Gateway URL

**Ongoing Operations:**
- Upload new documents: `setup-knowledge-base.ps1 -DocumentPath`
- Sync after changes: `setup-knowledge-base.ps1 -SyncOnly`
- Check status: `setup-knowledge-base.ps1 -GetStatus`


