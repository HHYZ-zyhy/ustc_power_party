工程科学学院
#include<bits/stdc++.h>
using namespace std;
void 6g(int t){//t表示剩余重投次数
	if(fl){//fl表示是否已进化
		memset(b,1,sizeof(b));//b表示骰子是否被选用
		memset(c,0,sizeof(c));//c表示骰子是否需重投
		if(t==0) return;
		if(a[0]<6) c[0]=1;//a表示骰子对应点数
		for(i=1;i<4;i++)
			if(a[i]<4) c[i]=1;
		if(a[4]<3) c[4]=1;
		ct();//ct()为重投函数
		6g(t-1);//进行重投后的重新选取
		return;
	}
	memset(b,0,sizeof(b));
	memset(c,0,sizeof(c));
	if(t==0){
		int ma[5]={5,5,5,5,5};//ma依次统计最大点数对应骰子编号
		for(i=0;i<5;i++){
			for(j=0;j<5;j++)
				if(a[i]>a[ma[j]]){
					for(k=j+1;k<5;k++)
						ma[k]=ma[k-1];
					ma[j]=i;break;
				}
		}
		for(i=0;i<3;i++) b[ma[i]]=1;
		return;
	}
	if(a[0]<6) c[0]=1;
	for(i=1;i<4;i++)
		if(a[i]<4) c[i]=1;
	if(a[4]<3) c[4]=1;
	ct();6g(t-1);
	return; 
}
int main(){
}
