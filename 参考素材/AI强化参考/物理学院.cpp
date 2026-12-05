物理学院：
#include<bits/stdc++.h>
using namespace std;
void 3g(int t){//t表示剩余重投次数 
	memset(c,1,sizeof(c));//c表示骰子是否需重投
	memset(b,0,sizeof(b));//b表示骰子是否被选用
	int sum;
	if(t==0){
		int ma[5]={5,5,5,5,5};//ma依次统计最大点数对应骰子编号
		for(i=0;i<5;i++){
			for(j=0;j<5;j++)
				if(a[i]>a[ma[j]]){//a表示骰子对应点数 
					for(k=j+1;k<5;k++)
						ma[k]=ma[k-1];
					ma[j]=i;break;
				}
		}
		sum=0;//sum统计点数相同的骰子对数
		for(i=1;i<5;i++)
			if(a[ma[i]]==a[ma[i-1]]){
				sum++;i++;
			}
		if(sum<2){
			for(i=0;i<4;i++) b[ma[i]]=1;
		}else{
			sum=2;
			for(i=1;sum>0;i++)
				if(a[ma[i]]==a[ma[i-1]]){
					b[ma[i]]=b[ma[i-1]]=1;
					i++;sum--;
				}
		}
		return;
	}
	if(a[3]==a[4]){
		if(a[3]==4||a[3]==3){
			c[3]=c[4]=0;
		}
	}else{
		if(a[3]==4) c[3]=0;
		if(a[4]==4) c[4]=0;
	}
	if((a[0]==6&&a[1]==6)||(a[0]==6&&a[2]==6)||(a[2]==6&&a[1]==6)){
		sum=2;
		for(i=0;sum>0;i++)
			if(a[i]==6){
				c[i]=0;sum--;
			}
		if(a[0]==4) c[0]=0;
		if(a[1]==4) c[1]=0;
		if(a[2]==4) c[2]=0;
	}else if((a[0]==5&&a[1]==5)||(a[0]==5&&a[2]==5)||(a[2]==5&&a[1]==5)){
		sum=2;
		for(i=0;sum>0;i++)
			if(a[i]==5){
				c[i]=0;sum--;
			}
		if(a[0]==4) c[0]=0;
		if(a[1]==4) c[1]=0;
		if(a[2]==4) c[2]=0;
	}else if((a[0]==4&&a[1]==4)||(a[0]==4&&a[2]==4)||(a[2]==4&&a[1]==4)){
		if(a[0]==4) c[0]=0;
		if(a[1]==4) c[1]=0;
		if(a[2]==4) c[2]=0;
	}else{
		if(a[0]==6) c[0]=0;
		if(a[1]==6) c[1]=0;
		if(a[2]==6) c[2]=0;
		if(a[0]==4) c[0]=0;
		if(a[1]==4) c[1]=0;
		if(a[2]==4) c[2]=0;
	}
	ct();//ct()为重投函数 
	3g(t-1);//进行重投后的重新选取
}
int main(){
}
